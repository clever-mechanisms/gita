import Foundation

extension GitWorkingTreeService {
    /// The working-tree status, timed (`indexRefreshWouldHelp`).
    func timedStatus() async throws -> CommandResult {
        index.withLock { $0.activeReads += 1 }
        defer { index.withLock { $0.activeReads -= 1 } }
        let start = ContinuousClock.now
        let result = try await queries.executor.execute([
            "status", "--porcelain=v2", "--branch", "-z", "--untracked-files=all",
        ])
        noteStatus(ContinuousClock.now - start, startedAt: start)
        return result
    }

    func recordIndexDirectory(_ directory: URL) { index.withLock { $0.directory = directory } }
}
