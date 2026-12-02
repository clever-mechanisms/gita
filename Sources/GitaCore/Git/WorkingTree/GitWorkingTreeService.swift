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
        get { index.withLock { $0.activeReads } }
        set { index.withLock { $0.activeReads = newValue } }
    }
}

struct IndexRefreshState: Sendable {
    var activeReads = 0
    var lastDuration = Duration.zero
    var directory: URL?
    var lastRefresh: ContinuousClock.Instant?
    var trial = IndexRefreshTrial.allowed
}
