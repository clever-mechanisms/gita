import Foundation

extension GitService {
    public func merge(ref: String, mode: GitMergeMode = .automatic) async throws -> GitOperationOutcome {
        try await operation.merge(ref: ref, mode: mode)
    }

    public func rebase(onto ref: String) async throws -> GitOperationOutcome {
        try await operation.rebase(onto: ref)
    }

    public func cherryPick(commit: String, mainline: Int? = nil) async throws -> GitOperationOutcome {
        try await operation.cherryPick(commit: commit, mainline: mainline)
    }

    public func revert(commit: String, mainline: Int? = nil) async throws -> GitOperationOutcome {
        try await operation.revert(commit: commit, mainline: mainline)
    }

    public func continueOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await operation.continueOperation(expected: expected)
    }

    public func skipOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await operation.skipOperation(expected: expected)
    }

    public func abortOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await operation.abortOperation(expected: expected)
    }

    /// Cherry-picks `commits` in the supplied order (callers pass oldest-first for replay), stopping on conflict.
    public func cherryPick(commits: [String]) async throws -> GitOperationOutcome {
        try await operation.cherryPick(commits: commits)
    }

    /// Reverts `commits` in the supplied order (callers pass newest-first), stopping on conflict.
    public func revert(commits: [String]) async throws -> GitOperationOutcome {
        try await operation.revert(commits: commits)
    }
}
