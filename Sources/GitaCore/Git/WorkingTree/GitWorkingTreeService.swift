import Foundation
import os

final class GitWorkingTreeService: Sendable {
    let queries: GitRepositoryQueries
    let object: GitObjectService
    let inspection: GitOperationInspection

    init(queries: GitRepositoryQueries, object: GitObjectService, inspection: GitOperationInspection) {
        self.queries = queries
        self.object = object
        self.inspection = inspection
    }

    let index = OSAllocatedUnfairLock(initialState: IndexRefreshState())

    var statusReads: Int {
        index.withLock { $0.activeReads }
    }
}

struct IndexRefreshState: Sendable {
    var activeReads = 0
    var lastDuration = Duration.zero
    var directory: URL?
    var lastRefresh: ContinuousClock.Instant?
    var trial = IndexRefreshTrial.allowed
}
