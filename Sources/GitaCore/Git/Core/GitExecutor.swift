import Foundation
import GitaSupport

/// Shared command runner, repository-root resolution and FIFO mutation gate for one checkout.
actor GitExecutor {
    let root: URL
    let runner: any CommandRunning
    private var resolvedRoot: URL?
    private var rootResolution: Task<URL, Error>?
    private var mutationBusy = false
    private var mutationWaiters: [(id: UUID, continuation: CheckedContinuation<Void, Error>)] = []
    init(standardizedRoot: URL, runner: any CommandRunning) {
        self.root = standardizedRoot
        self.runner = runner
    }

    /// Resolve once before every entry point, including a write without a prior snapshot.
    /// Porcelain paths are relative to the repository root, not to the selected subfolder.
    func repositoryRoot() async throws -> URL {
        if let resolvedRoot { return resolvedRoot }
        if let rootResolution { return try await rootResolution.value }
        let runner = runner
        let selected = root
        let task = Task {
            let result = try await runner.run(
                CommandRequest.git(
                    ["--no-optional-locks", "rev-parse", "--show-toplevel"], directory: selected, timeout: 10,
                    outputLimit: 64 * 1_024))
            let path = GitOutput.withoutTerminalLF(result.text)
            guard result.exitCode == 0, path.hasPrefix("/") else { throw GitError.notRepository }
            return URL(fileURLWithPath: path, isDirectory: true).resolvingSymlinksInPath()
        }
        rootResolution = task
        defer { rootResolution = nil }
        let result = try await task.value
        resolvedRoot = result
        return result
    }

    // MARK: Mutation gate

    /// Runs `operation` alone among this service's mutations, in call order. Actor reentrancy must not let
    /// preflight reads race a preceding mutation.
    func mutate<T: Sendable>(
        _ operation: @escaping @Sendable (isolated GitExecutor) async throws -> T
    ) async throws -> T {
        try await acquireMutation()
        defer { releaseMutation() }
        try Task.checkCancellation()
        return try await operation(self)
    }

    func mutate(_ arguments: [String], timeout: GitTimeout = .standard) async throws {
        try await mutate { service in _ = try await service.execute(arguments, timeout: timeout, mutation: true) }
    }

    private func acquireMutation() async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else if !mutationBusy {
                    mutationBusy = true
                    continuation.resume()
                } else {
                    mutationWaiters.append((id, continuation))
                }
            }
        } onCancel: {
            Task { await self.cancelMutationWaiter(id) }
        }
    }

    private func cancelMutationWaiter(_ id: UUID) {
        guard let index = mutationWaiters.firstIndex(where: { $0.id == id }) else { return }
        mutationWaiters.remove(at: index).continuation.resume(throwing: CancellationError())
    }

    private func releaseMutation() {
        if mutationWaiters.isEmpty {
            mutationBusy = false
        } else {
            mutationWaiters.removeFirst().continuation.resume()
        }
    }
}
