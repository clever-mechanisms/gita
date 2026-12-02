import Foundation

extension GitService {
    /// Loads reflog entries for `ref` (defaults to `HEAD`) and marks commits unreachable from any ref or `HEAD`.
    public func reflog(ref: String = "HEAD", limit: Int = 200) async throws -> [ReflogEntry] {
        try await reflog.reflog(ref: ref, limit: limit)
    }

    /// Returns the files changed by one reflog commit (including orphaned commits).
    public func reflogChangedFiles(commitID: String) async throws -> [FileChange] {
        try await reflog.reflogChangedFiles(commitID: commitID)
    }

    /// Returns the unified diff of one file (or commit if `path` is nil) for a reflog commit.
    public func reflogCommitDiff(commitID: String, path: String? = nil) async throws -> String {
        try await reflog.reflogCommitDiff(commitID: commitID, path: path)
    }

    /// Creates and checks out a new local branch at a reflog commit to rescue or revisit it.
    public func createBranchFromReflog(name: String, commitID: String) async throws {
        try await reflog.createBranchFromReflog(name: name, commitID: commitID)
    }
}
