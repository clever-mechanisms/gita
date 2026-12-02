import Foundation

extension GitService {
    public func previewInteractiveRebase(after commitID: String) async throws -> GitInteractiveRebasePlan {
        try await rebase.previewInteractiveRebase(after: commitID)
    }

    public func startInteractiveRebase(
        _ expected: GitInteractiveRebasePlan, steps: [GitRebaseStep]
    ) async throws -> GitOperationOutcome {
        try await rebase.startInteractiveRebase(expected, steps: steps)
    }
}
