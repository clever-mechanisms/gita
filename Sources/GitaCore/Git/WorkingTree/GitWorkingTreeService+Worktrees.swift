import Foundation
import GitaSupport

/// Linked worktrees and stashes.
extension GitWorkingTreeService {
    func addWorktree(path: URL, branch: String) async throws {
        try await queries.executor.mutate { git in
            try await self.queries.validateBranch(branch)
            try await self.requireOtherWorktree(path)
            let exists = try await git.execute(
                ["show-ref", "--verify", "--quiet", "refs/heads/" + branch], allowFailure: true)
            let arguments =
                exists.exitCode == 0
                ? ["worktree", "add", "--", path.path, branch]
                : ["worktree", "add", "-b", branch, "--", path.path, "HEAD"]
            _ = try await git.execute(arguments, mutation: true)
        }
    }

    func removeWorktree(path: URL) async throws {
        try await requireOtherWorktree(path)
        try await queries.executor.mutate(["worktree", "remove", "--", path.path])
    }

    private func requireOtherWorktree(_ path: URL) async throws {
        let currentRoot = try await queries.executor.repositoryRoot()
        guard path.isFileURL, !path.path.contains("\0"), path.resolvingSymlinksInPath() != currentRoot else {
            throw GitError.invalidPath
        }
    }

    func stash(message: String) async throws {
        guard !message.contains("\0") else { throw CommandError.invalidArgument }
        try await queries.executor.mutate([
            "stash", "push", "--include-untracked", "-m", message.isEmpty ? "Gita" : message,
        ])
    }

    func applyStash(ref: String, expectedCommitID: String? = nil) async throws {
        guard GitInput.isStashReference(ref) else { throw GitError.invalidReference }
        try await queries.executor.mutate { git in
            if let expectedCommitID {
                guard GitParsers.isObjectID(expectedCommitID) else { throw GitError.invalidReference }
                let resolved = try await git.execute(
                    ["rev-parse", "--verify", "--quiet", "--end-of-options", ref + "^{commit}"], allowFailure: true)
                guard resolved.exitCode == 0, GitOutput.withoutTerminalLF(resolved.text) == expectedCommitID else {
                    throw GitError.staleReference
                }
            }
            _ = try await git.execute(["stash", "apply", "--index", ref], mutation: true)
        }
    }
}
