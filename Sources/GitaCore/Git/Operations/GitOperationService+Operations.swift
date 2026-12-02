import Foundation

/// Merge, rebase, cherry-pick and revert, and continuing, skipping or aborting the stopped one.
struct GitOperationService: Sendable {
    let queries: GitRepositoryQueries
    let object: GitObjectService
    let inspection: GitOperationInspection
    let rebase: GitRebaseService

    func merge(ref: String, mode: GitMergeMode = .automatic) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            try await self.inspection.requireCleanOperationStart()
            let sha = try await self.queries.resolveCommit(ref, verify: true)
            return try await self.runOperation([
                "merge", "--no-edit", "--commit", "--no-squash", "--no-autostash", mode.flag, sha,
            ])
        }
    }

    func rebase(onto ref: String) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            try await self.inspection.requireCleanOperationStart()
            let sha = try await self.queries.resolveCommit(ref, verify: true)
            return try await self.runOperation([
                "rebase", "--merge", "--no-autostash", "--no-autosquash",
                "--no-update-refs", "--no-fork-point", "--no-rebase-merges", sha,
            ])
        }
    }

    func cherryPick(commit: String, mainline: Int? = nil) async throws -> GitOperationOutcome {
        try await applyCommitOperation("cherry-pick", commit: commit, mainline: mainline)
    }

    func revert(commit: String, mainline: Int? = nil) async throws -> GitOperationOutcome {
        try await applyCommitOperation("revert", commit: commit, mainline: mainline)
    }

    /// A merge commit needs an explicit mainline parent; any other commit must not get one.
    private func applyCommitOperation(
        _ command: String, commit: String, mainline: Int?
    ) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            try await self.inspection.requireCleanOperationStart()
            let details = try await self.object.commitDetails(ref: commit)
            let parents = details.commit.parents.count
            if parents > 1 {
                guard let mainline, (1...parents).contains(mainline) else {
                    throw OperationError.mainlineRequired
                }
            } else if mainline != nil {
                throw OperationError.mainlineNotNeeded
            }
            return try await self.runOperation(
                [command, "--no-edit"] + (mainline.map { ["--mainline", String($0)] } ?? []) + [details.commit.id])
        }
    }

    func continueOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            let state = try await self.requireOperation(expected)
            guard try await self.inspection.unmergedIndex().isEmpty else { throw GitError.unresolvedConflicts }
            return try await self.runOperation([state.kind.command, "--continue"])
        }
    }

    func skipOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            let state = try await self.requireOperation(expected)
            guard state.canSkip else {
                throw OperationError.mergeCannotBeSkipped
            }
            return try await self.runOperation([state.kind.command, "--skip"])
        }
    }

    func abortOperation(expected: GitOperationState) async throws -> GitOperationOutcome {
        try await queries.executor.mutate { _ in
            let state = try await self.requireOperation(expected)
            return try await self.runOperation([state.kind.command, "--abort"])
        }
    }

    private func requireOperation(_ expected: GitOperationState) async throws -> GitOperationState {
        guard let actual = try await inspection.operationState(), actual.kind == expected.kind,
            actual.identity == expected.identity
        else { throw GitError.operationChanged }
        return actual
    }

    func runOperation(_ arguments: [String]) async throws -> GitOperationOutcome {
        if let outcome = try await rebase.resumeInteractiveRebaseIfOwned(arguments) { return outcome }
        let result = try await queries.executor.execute(
            GitArguments.configOptions(GitArguments.operationOverrides) + arguments, timeout: .untilIdle,
            allowFailure: true, mutation: true)
        if let state = try await inspection.operationState() {
            let diagnostic = result.stderr.isEmpty ? result.stdout : result.stderr
            let message =
                diagnostic.isEmpty
                ? String(localized: "Resolve the pending changes, then continue.")
                : GitExecutor.failure(CommandResult(stdout: Data(), stderr: diagnostic, exitCode: result.exitCode))
                    .localizedDescription
            return .stopped(state, message)
        }
        guard result.exitCode == 0 else { throw GitExecutor.failure(result) }
        return .completed
    }
}
