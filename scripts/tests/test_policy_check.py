import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import policy_check


class PolicyCheckTests(unittest.TestCase):
    def make_tree(self, files: dict[str, str]) -> tempfile.TemporaryDirectory[str]:
        tmp = tempfile.TemporaryDirectory()
        root = pathlib.Path(tmp.name)
        for rel, content in files.items():
            target = root / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(content, encoding="utf-8")
        return tmp

    def test_rejects_shell_command_and_raw_process(self):
        with self.make_tree({
            "Sources/GitaCore/BadShell.swift": 'let req = CommandRequest(executable: "/bin/sh", arguments: ["-c", "ls"])\n',
            "Sources/GitaCore/BadProc.swift": "let p = Process()\n",
        }) as tmp:
            failures = policy_check.check_argv_and_process(pathlib.Path(tmp))
            self.assertEqual(len(failures), 2)
            self.assertTrue(any("BadShell.swift" in f for f in failures))
            self.assertTrue(any("BadProc.swift" in f for f in failures))

    def test_allows_constant_gita_gh_but_rejects_interpolation(self):
        with self.make_tree({
            "Sources/GitaCore/Providers/GitHub/Accounts/GitHubAccountCommand.swift": (
                'enum GitHubAccountCommand {\n'
                '    static let shell = "/bin/sh"\n'
                '    static let script = #"""\nexec gh "$@"\n"""#\n'
                '}\n'
            ),
        }) as tmp:
            self.assertEqual(policy_check.check_argv_and_process(pathlib.Path(tmp)), [])

        with self.make_tree({
            "Sources/GitaCore/Providers/GitHub/Accounts/GitHubAccountCommand.swift": (
                'enum GitHubAccountCommand {\n'
                '    static let shell = "/bin/sh"\n'
                '    static let script = """\nexec gh \\(user)\n"""\n'
                '}\n'
            ),
        }) as tmp:
            failures = policy_check.check_argv_and_process(pathlib.Path(tmp))
            self.assertEqual(len(failures), 1)
            self.assertIn("interpolation", failures[0])

    def test_enforces_target_boundaries_and_entry_point(self):
        with self.make_tree({
            "Sources/GitaCore/BadUI.swift": "import AppKit\nstruct X {}\n",
            "Sources/GitaAgentHelper/BadUI.swift": "import SwiftUI\nstruct Y {}\n",
            "Sources/GitaApp/main.swift": "import GitaUI\nrun()\n",
            "Sources/GitaApp/Extra.swift": "struct Extra {}\n",
        }) as tmp:
            failures = policy_check.check_target_boundaries(pathlib.Path(tmp))
            self.assertEqual(len(failures), 3)

    def test_enforces_bundled_licenses_presence_and_compatibility(self):
        with self.make_tree({
            "Resources/Fonts/GoodFont/OFL.txt": "SIL Open Font License, Version 1.1\n",
            "Resources/Fonts/MissingLic/font.ttf": "binary",
            "Resources/Fonts/CopyleftFont/LICENSE": "GNU General Public License v3\n",
            "Resources/ThirdParty/ThirdParty-Notices.txt": "Notices\n",
            "Resources/ThirdParty/Tool-LICENSE.txt": "MIT License\nPermission is hereby granted, free of charge\n",
        }) as tmp:
            failures = policy_check.check_bundled_licenses(pathlib.Path(tmp))
            self.assertEqual(len(failures), 2)
            self.assertTrue(any("MissingLic" in f for f in failures))
            self.assertTrue(any("CopyleftFont" in f and "incompatible" in f for f in failures))

    def test_enforces_test_isolation(self):
        with self.make_tree({
            "Tests/GitaCoreTests/GoodResourceTest.swift": 'let url = URL(fileURLWithPath: #filePath).appendingPathComponent("Resources")\n',
            "Tests/GitaCoreTests/BadRepoTest.swift": 'let s = GitService(root: URL(fileURLWithPath: #filePath))\n',
        }) as tmp:
            failures = policy_check.check_test_isolation(pathlib.Path(tmp))
            self.assertTrue(any("BadRepoTest.swift" in f for f in failures))
            self.assertFalse(any("GoodResourceTest.swift" in f for f in failures))

    def test_detects_lifecycle_flag_clusters_on_mutable_types_only(self):
        with self.make_tree({
            "Sources/GitaUI/DisplaySnapshot.swift": (
                "struct DisplaySnapshot {\n"
                "    var isBusy = false\n"
                "    var error: String?\n"
                "}\n"
            ),
            "Sources/GitaUI/BadPresenter.swift": (
                "final class BadPresenter {\n"
                "    var isLoading = false\n"
                "    var errorMessage: String?\n"
                "}\n"
            ),
            "Sources/GitaUI/BadState.swift": (
                "struct BadState {\n"
                "    var isRefreshing = false\n"
                "    var refreshTask: Task<Void, Never>?\n"
                "    mutating func begin() { isRefreshing = true }\n"
                "}\n"
            ),
            "Sources/GitaUI/BadReflogPresenter.swift": (
                "final class BadReflogPresenter {\n"
                "    private(set) var isCreatingBranch = false\n"
                "    private(set) var recoveryMessage: String?\n"
                "    private let listTask = LatestTask()\n"
                "}\n"
            ),
            "Sources/GitaUI/MultiTypeClean.swift": (
                "struct PureDisplay {\n"
                "    var isLoadingFiles = false\n"
                "}\n"
                "final class SeparateOwner {\n"
                "    var compareTask: Task<Void, Never>?\n"
                "}\n"
            ),
        }) as tmp:
            failures = policy_check.check_lifecycle_flag_clusters(pathlib.Path(tmp))
            self.assertEqual(len(failures), 3)
            self.assertTrue(any("BadPresenter.swift" in f for f in failures))
            self.assertTrue(any("BadState.swift" in f for f in failures))
            self.assertTrue(any("BadReflogPresenter.swift" in f for f in failures))
            self.assertFalse(any("DisplaySnapshot.swift" in f for f in failures))
            self.assertFalse(any("MultiTypeClean.swift" in f for f in failures))
