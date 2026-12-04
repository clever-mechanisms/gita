#!/usr/bin/env python3
"""Enforce Gita repository policies that used to live only in prose docs.

Checks:
  1. Argv-only commands: no shell executables in CommandRequest/ProviderCommand/Process
     outside the allowlisted constant `gita-gh` script in GitHubAccountCommand.swift,
     no string interpolation in GitHubAccountCommand.script, and no raw Foundation.Process()
     outside the two documented pipe/codesign helpers.
  2. Bundled third-party resources carry MIT-compatible license files beside them.
  3. Target boundaries: no AppKit/Cocoa/SwiftUI in GitaCore or GitaAgentHelper;
     Sources/GitaApp stays entry-point-only (`main.swift`).
  4. Test repository isolation: tests never point GitService/GitExecutor at the checkout
     root (`#filePath` is only used to read bundled `Resources/`).
  5. Lifecycle state machines: mutable production types (classes, actors, or mutating structs)
     do not combine a stored lifecycle Bool (`isLoading`/`isBusy`/...) with a stored optional
     error or `Task<` property; model lifecycles as one enum instead.
"""
from __future__ import annotations

import pathlib
import re
import sys

SHELL_BASENAMES = ("sh", "zsh", "bash", "dash", "ksh", "fish", "csh", "tcsh")
SHELL_PATTERN = r'(?:/bin/|/usr/bin/)?(?:' + "|".join(SHELL_BASENAMES) + r')'

COMMAND_SHELL_RE = re.compile(
    r'(?:CommandRequest|ProviderCommand)\s*\([^)]*executable\s*:\s*"' + SHELL_PATTERN + r'"',
    re.DOTALL,
)
ASSIGN_SHELL_RE = re.compile(
    r'\b(?:executable|executableURL)\s*=\s*(?:URL\(fileURLWithPath:\s*)?"' + SHELL_PATTERN + r'"'
)
RAW_PROCESS_RE = re.compile(r'\bProcess\s*\(\s*\)')

ALLOWED_SHELL_COMMAND_FILES = {
    "Sources/GitaCore/Providers/GitHub/Accounts/GitHubAccountCommand.swift",
}
ALLOWED_RAW_PROCESS_FILES = {
    "Sources/GitaCore/Storage/GitIgnoreInput.swift",
    "Sources/GitaUI/Updates/UpdateFeedPolicy.swift",
}

UI_IMPORT_RE = re.compile(r'^\s*import\s+(?:AppKit|Cocoa|SwiftUI)\b', re.MULTILINE)
GIT_SERVICE_REAL_PATH_RE = re.compile(
    r'\bGitService\s*\([^)]*(?:#filePath|currentDirectoryPath|homeDirectoryForCurrentUser|NSHomeDirectory)'
)
TEST_FILEPATH_MUTATION_RE = re.compile(r'#filePath')

STORED_LIFECYCLE_BOOL_RE = re.compile(
    r'^\s*(?:(?:private|fileprivate|internal|public)\s+)?(?:private\(set\)\s+)?'
    r'var\s+(is(?:Loading|Fetching|Refreshing|Busy|Scanning|Working|Saving|Submitting|Creating|Deleting|Updating|'
    r'Applying|Restoring|Rebasing|Merging|Checking)\w*|is\w+InFlight)\b'
    r'\s*(?::\s*Bool)?\s*=',
    re.MULTILINE,
)
STORED_LIFECYCLE_PAIR_RE = re.compile(
    r'^\s*(?:(?:private|fileprivate|internal|public)\s+)?(?:private\(set\)\s+)?'
    r'(?:var\s+(\w*(?:[Ee]rror|[Ff]ailure|[Mm]essage|[Ss]tatus)\w*)\s*:\s*[^={\n]+\?|'
    r'var\s+(\w*[Tt]ask\w*)\s*:\s*Task<|'
    r'(?:let|var)\s+(\w*[Tt]ask\w*)\s*=\s*LatestTask\()',
    re.MULTILINE,
)
TYPE_DECL_RE = re.compile(r'\b(class|actor|struct)\s+(\w+)\b[^{]*\{')

MIT_COMPATIBLE_MARKERS = (
    "mit license",
    "permission is hereby granted, free of charge",
    "apache license",
    "sil open font license",
    "cc0 1.0",
    "redistribution and use in source and binary forms",
    "bitstream vera",
    "isc license",
)
INCOMPATIBLE_LICENSE_MARKERS = (
    "gnu general public license",
    "gnu affero general public license",
    "gnu lesser general public license",
    "server side public license",
    "creative commons attribution-noncommercial",
    "commons clause",
)


def strip_comments(source: str) -> str:
    """Remove // and /* */ comments while keeping line structure."""
    without_block = re.sub(r'/\*.*?\*/', '', source, flags=re.DOTALL)
    return re.sub(r'//[^\n]*', '', without_block)


def check_argv_and_process(root: pathlib.Path) -> list[str]:
    failures: list[str] = []
    sources_dir = root / "Sources"
    if not sources_dir.is_dir():
        return failures
    for path in sorted(sources_dir.rglob("*.swift")):
        rel = path.relative_to(root).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        code = strip_comments(text)
        if rel not in ALLOWED_SHELL_COMMAND_FILES:
            if COMMAND_SHELL_RE.search(code) or ASSIGN_SHELL_RE.search(code):
                failures.append(
                    f"{rel}: shell executable passed to command runner (only GitHubAccountCommand gita-gh is allowed)"
                )
        else:
            match = re.search(r'static\s+let\s+script\s*=\s*#?"""(.*?)"""#?', text, re.DOTALL)
            if not match:
                failures.append(f"{rel}: expected constant `static let script` literal")
            elif r'\(' in match.group(1):
                failures.append(f"{rel}: `script` must stay a constant literal with no Swift interpolation")
        if rel not in ALLOWED_RAW_PROCESS_FILES and RAW_PROCESS_RE.search(code):
            failures.append(
                f"{rel}: direct Foundation.Process() bypasses CommandRunner; use CommandRequest/CommandRunner"
            )
    return failures


def check_target_boundaries(root: pathlib.Path) -> list[str]:
    failures: list[str] = []
    for sub in ("Sources/GitaCore", "Sources/GitaAgentHelper"):
        base = root / sub
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*.swift")):
            rel = path.relative_to(root).as_posix()
            code = strip_comments(path.read_text(encoding="utf-8", errors="replace"))
            if UI_IMPORT_RE.search(code):
                failures.append(f"{rel}: UI framework import not allowed in {sub}")
    app_dir = root / "Sources/GitaApp"
    if app_dir.is_dir():
        swift_files = sorted(p.name for p in app_dir.rglob("*.swift"))
        if swift_files != ["main.swift"]:
            failures.append(f"Sources/GitaApp: expected entry point only (main.swift), found {swift_files}")
        else:
            lines = [
                line for line in (app_dir / "main.swift").read_text(encoding="utf-8").splitlines()
                if line.strip() and not line.strip().startswith("//")
            ]
            if len(lines) > 25:
                failures.append(f"Sources/GitaApp/main.swift: entry point has {len(lines)} code lines (limit 25)")
    return failures


def is_license_file(path: pathlib.Path) -> bool:
    upper = path.name.upper()
    return path.is_file() and (
        upper.startswith("LICENSE") or upper.endswith("LICENSE.TXT") or upper == "OFL.TXT"
    )


def check_bundled_licenses(root: pathlib.Path) -> list[str]:
    failures: list[str] = []
    resources = root / "Resources"
    if not resources.is_dir():
        return failures

    required_dirs: list[pathlib.Path] = []
    for parent_name in ("Fonts", "ReviewSkills"):
        parent = resources / parent_name
        if parent.is_dir():
            required_dirs.extend(sorted(p for p in parent.iterdir() if p.is_dir()))
    for fixed in ("AgentMarks", "ProviderMarks", "Terminal/xterm", "ThirdParty"):
        candidate = resources / fixed
        if candidate.is_dir():
            required_dirs.append(candidate)

    for folder in required_dirs:
        licenses = [p for p in folder.iterdir() if is_license_file(p)]
        rel = folder.relative_to(root).as_posix()
        if not licenses:
            failures.append(f"{rel}: bundled third-party directory is missing a license file beside it")
            continue
        for lic in sorted(licenses):
            text = lic.read_text(encoding="utf-8", errors="replace").lower()
            lic_rel = lic.relative_to(root).as_posix()
            bad = [marker for marker in INCOMPATIBLE_LICENSE_MARKERS if marker in text]
            if bad:
                failures.append(f"{lic_rel}: license incompatible with MIT ({bad[0]})")
            elif not any(marker in text for marker in MIT_COMPATIBLE_MARKERS):
                failures.append(f"{lic_rel}: unrecognized license (expected MIT-compatible license)")

    notices = resources / "ThirdParty/ThirdParty-Notices.txt"
    if (resources / "ThirdParty").is_dir() and not notices.is_file():
        failures.append("Resources/ThirdParty/ThirdParty-Notices.txt: missing third-party notices file")
    return failures


def check_test_isolation(root: pathlib.Path) -> list[str]:
    failures: list[str] = []
    tests_dir = root / "Tests"
    if not tests_dir.is_dir():
        return failures
    for path in sorted(tests_dir.rglob("*.swift")):
        rel = path.relative_to(root).as_posix()
        code = strip_comments(path.read_text(encoding="utf-8", errors="replace"))
        if GIT_SERVICE_REAL_PATH_RE.search(code):
            failures.append(f"{rel}: GitService must run on temporary fixture repositories, never checkout/home paths")
        if TEST_FILEPATH_MUTATION_RE.search(code) and "Resources" not in code:
            failures.append(f"{rel}: #filePath in tests is only permitted for read-only bundled Resources/ lookup")
    return failures


def iter_type_bodies(code: str):
    """Yield (kind, name, body) for each class/actor/struct declaration using brace matching."""
    for match in TYPE_DECL_RE.finditer(code):
        kind, name = match.group(1), match.group(2)
        start = match.end()
        depth = 1
        i = start
        while i < len(code) and depth > 0:
            ch = code[i]
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            i += 1
        yield kind, name, code[start : max(start, i - 1)]


def check_lifecycle_flag_clusters(root: pathlib.Path) -> list[str]:
    failures: list[str] = []
    sources_dir = root / "Sources"
    if not sources_dir.is_dir():
        return failures
    for path in sorted(sources_dir.rglob("*.swift")):
        rel = path.relative_to(root).as_posix()
        code = strip_comments(path.read_text(encoding="utf-8", errors="replace"))
        for kind, name, body in iter_type_bodies(code):
            if kind == "struct" and not re.search(r'\bmutating\s+func\b', body):
                continue
            bools = STORED_LIFECYCLE_BOOL_RE.findall(body)
            if not bools:
                continue
            pairs = [next(x for x in m if x) for m in STORED_LIFECYCLE_PAIR_RE.findall(body)]
            if pairs:
                failures.append(
                    f"{rel} ({name}): lifecycle flag cluster ({', '.join(bools)} with {', '.join(pairs)}); "
                    "model the lifecycle as one enum"
                )
    return failures


def run_all(root: pathlib.Path) -> list[str]:
    return (
        check_argv_and_process(root)
        + check_target_boundaries(root)
        + check_bundled_licenses(root)
        + check_test_isolation(root)
        + check_lifecycle_flag_clusters(root)
    )


def main() -> int:
    root = pathlib.Path(__file__).resolve().parents[1]
    failures = run_all(root)
    if failures:
        print("\n".join(failures))
        return 1
    print("Policy checks passed (argv, licenses, boundaries, test isolation, lifecycle enums)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
