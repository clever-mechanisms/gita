import Foundation

extension GitService {
    public func executeCleanup(_ selection: CleanupBatchSelection) async throws -> CleanupBatchResult {
        try await cleanup.executeCleanup(selection)
    }

    public func scanCleanupCandidates(
        staleThresholdDays: Int = 30, now: Date = Date(), worktreeIdleThresholdDays: Int = 14
    ) async throws -> CleanupScanReport {
        try await cleanup.scanCleanupCandidates(
            staleThresholdDays: staleThresholdDays, now: now, worktreeIdleThresholdDays: worktreeIdleThresholdDays)
    }
}
