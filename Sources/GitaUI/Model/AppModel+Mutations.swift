import Foundation
import GitaCore

/// Git mutations. One runs at a time; each shows its status while it runs and reads the repository again after.
extension AppModel {
    /// The envelope every mutation shares: busy from here to `endMutation`, which reads the repository again
    /// (unless another one opened meanwhile). Returns the generation the mutation started in.
    private func beginMutation(_ statusText: String) -> Int {
        isMutating = true
        RemoteMonitor.shared.cancelBackgroundFetch(for: root)
        setStatus(statusText)
        emit(.status)
        return generation
    }

    /// `title` names the mutation in the toolbar's result (nil shows none).
    private func endMutation(_ started: Int, _ title: String? = nil, _ outcome: MutationResult.Outcome = .completed) {
        if outcome == .completed, let title {
            if title == String(localized: "Fetch") || title == String(localized: "Fetch remote") {
                RemoteMonitor.shared.didCompleteManualSync(for: root, reenableAuth: true)
            } else if title == String(localized: "Pull") || title == String(localized: "Push") {
                RemoteMonitor.shared.didCompleteManualSync(for: root, reenableAuth: false)
            }
        }
        endMutation(started) {
            if let title { lastMutation = MutationResult(title: title, outcome: outcome) }
            refresh()
        }
    }

    /// Not busy any more: `then` runs for the repository the mutation started in. When another one opened meanwhile,
    /// its first read waited for the mutation (`pendingRefresh`) and starts now instead.
    private func endMutation(_ started: Int, then: () -> Void) {
        isMutating = false
        if started == generation {
            then()
        } else if pendingRefresh {
            refresh()
        }
        emit(.status)
    }

    /// Reviewed actions run only on the repository they were reviewed for, and never beside another mutation.
    private func requireIdle(_ expected: GitService, reopen review: StaleStateError.Review) throws {
        guard service === expected else { throw StaleStateError.repositoryChanged(review) }
        guard !isMutating else { throw StaleStateError.busy }
    }

    /// Logs the outcome; a stopped operation (conflicts, an edit stop) shows the Changes page.
    @discardableResult
    private func record(
        _ outcome: GitOperationOutcome, title: String, generation current: Int
    ) -> MutationResult.Outcome {
        switch outcome {
        case .completed:
            log(title, String(localized: "Completed"))
            return .completed
        case .stopped(let state, let diagnostic):
            log(String(localized: "\(state.kind.localizedTitle) paused"), diagnostic)
            if current == generation {
                staged = false
                section = .changes
            }
            return .paused
        }
    }

    /// Clone or initialize, then open the result. A failure leaves the open repository as it was: only a refresh
    /// asked for meanwhile runs, and the status says the clone or initialize failed.
    func acquire(remote: String?, destination: URL) {
        guard !isMutating else { return }
        let title = remote == nil ? String(localized: "Initialize repository") : String(localized: "Clone repository")
        let current = beginMutation(String(localized: "\(title)…"))
        Task {
            do {
                let result =
                    if let remote {
                        try await GitService.clone(remote: remote, to: destination)
                    } else {
                        try await GitService.initialize(at: destination)
                    }
                log(title, String(localized: "Completed"))
                endMutation(current) { open(result) }
            } catch {
                endMutation(current) {
                    if pendingRefresh { refresh() }
                    setStatus(String(localized: "\(title) failed"), failed: true)
                }
                log(title, error.localizedDescription, failed: true)
                showError(title, error.localizedDescription)
            }
        }
    }

    func perform(
        _ title: String, onSuccess: (() -> Void)? = nil,
        onFailure: (@MainActor (String, Error) -> Void)? = nil,
        operation: @escaping @Sendable (GitService) async throws -> Void
    ) {
        performWithResult(title, onSuccess: { _ in onSuccess?() }, onFailure: onFailure, operation: operation)
    }

    func performWithResult<Result: Sendable>(
        _ title: String, onSuccess: (@MainActor (Result) -> Void)? = nil,
        onFailure: (@MainActor (String, Error) -> Void)? = nil,
        operation: @escaping @Sendable (GitService) async throws -> Result
    ) {
        guard let service, !isMutating else { return }
        let current = beginMutation(String(localized: "\(title)…"))
        Task {
            var outcome = MutationResult.Outcome.failed
            do {
                let value = try await operation(service)
                log(title, String(localized: "Completed"))
                outcome = .completed
                if current == generation { onSuccess?(value) }
            } catch {
                log(title, error.localizedDescription, failed: true)
                if let onFailure {
                    if current == generation { onFailure(title, error) }
                } else {
                    showError(title, error.localizedDescription)
                }
            }
            endMutation(current, title, outcome)
        }
    }

    func performGitOperation(
        _ title: String,
        onFailure: (@MainActor (String, Error) -> Void)? = nil,
        operation: @escaping @Sendable (GitService) async throws -> GitOperationOutcome
    ) {
        guard let service, !isMutating else { return }
        let current = beginMutation(String(localized: "\(title)…"))
        Task {
            var outcome = MutationResult.Outcome.failed
            do {
                outcome = record(try await operation(service), title: title, generation: current)
            } catch {
                log(title, error.localizedDescription, failed: true)
                if let onFailure {
                    if current == generation { onFailure(title, error) }
                } else {
                    showError(title, error.localizedDescription)
                }
            }
            endMutation(current, title, outcome)
        }
    }

    func resolveConflict(
        _ document: ConflictDocument, resolution: ConflictResolution, using expectedService: GitService
    ) async throws {
        try requireIdle(expectedService, reopen: .conflict)
        let current = beginMutation(RepositoryStatusText.resolvingConflict.rawValue)
        defer { endMutation(current) }
        do {
            try await expectedService.resolveConflict(document, resolution: resolution)
            log(String(localized: "Resolved conflict"), document.path)
        } catch {
            log(String(localized: "Conflict resolution failed"), error.localizedDescription, failed: true)
            throw error
        }
    }

    func applyInteractiveRebase(
        _ expected: GitInteractiveRebasePlan, steps: [GitRebaseStep], using expectedService: GitService
    ) async throws {
        try requireIdle(expectedService, reopen: .rebasePlan)
        let title = String(localized: "Interactive rebase")
        let current = beginMutation(RepositoryStatusText.rebasing.rawValue)
        var result = MutationResult.Outcome.failed
        defer { endMutation(current, title, result) }
        do {
            let outcome = try await expectedService.startInteractiveRebase(expected, steps: steps)
            result = record(outcome, title: title, generation: current)
            if case .completed = outcome, current == generation { section = .history }
        } catch {
            log(String(localized: "Interactive rebase failed"), error.localizedDescription, failed: true)
            throw error
        }
    }

    func applyReset(_ expected: GitResetPreview, mode: GitResetMode, using expectedService: GitService) async throws {
        try await applyReviewed(String(localized: "Reset branch"), using: expectedService, reopen: .action) { service in
            try await service.reset(expected, mode: mode)
        }
        if mode != .hard {
            staged = mode == .soft
            section = .changes
        }
    }

    /// Runs a reviewed write only on the service it was reviewed for, and reports errors to the sheet.
    func applyReviewed(
        _ title: String, using service: GitService, reopen review: StaleStateError.Review,
        operation: (GitService) async throws -> Void
    ) async throws {
        try requireIdle(service, reopen: review)
        let current = beginMutation(String(localized: "\(title)…"))
        var outcome = MutationResult.Outcome.failed
        defer { endMutation(current, title, outcome) }
        do {
            try await operation(service)
            log(title, String(localized: "Completed"))
            outcome = .completed
        } catch {
            log(title, error.localizedDescription, failed: true)
            throw error
        }
    }
}
