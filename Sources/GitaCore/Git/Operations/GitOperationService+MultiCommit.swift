import Foundation

/// Multi-commit cherry-pick and revert operations (always run inside `mutate`, checking clean start first).
extension GitOperationService {
    func cherryPick(commits: [String]) async throws -> GitOperationOutcome {
        try await applyCommitSequence("cherry-pick", commits: commits)
    }

    func revert(commits: [String]) async throws -> GitOperationOutcome {
        try await applyCommitSequence("revert", commits: commits)
    }

    private func applyCommitSequence(_ command: String, commits: [String]) async throws -> GitOperationOutcome {
        guard !commits.isEmpty else { throw CommandError.invalidArgument }
        return try await queries.executor.mutate { _ in
            try await self.inspection.requireCleanOperationStart()
            var resolved: [String] = []
            for commit in commits {
                let details = try await self.object.commitDetails(ref: commit)
                guard details.commit.parents.count <= 1 else {
                    throw OperationError.mainlineRequired
                }
                resolved.append(details.commit.id)
            }
            return try await self.runOperation([command, "--no-edit"] + resolved)
        }
    }
}
