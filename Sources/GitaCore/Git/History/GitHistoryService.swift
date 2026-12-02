import Foundation
import os

actor GitHistoryService {
    let queries: GitRepositoryQueries
    let object: GitObjectService
    let workingTree: GitWorkingTreeService

    init(queries: GitRepositoryQueries, object: GitObjectService, workingTree: GitWorkingTreeService) {
        self.queries = queries
        self.object = object
        self.workingTree = workingTree
    }

    var history = HistoryCacheState()
    /// The independent tips of the last history walk, while the references stay the same (`walkRevisions`).
    var walkTipCache: WalkTips.Cache?
    /// The walk further history pages continue (`streamedHistory`).
    var historyStream: HistoryStream?
    /// A scope whose tips did not reduce enough to pay, and until when it walks Git's own arguments.
    var walkTipsUnhelpful: (scope: HistoryScope, until: ContinuousClock.Instant)?
    /// `objects/info` of this repository, where a commit-graph lives.
    var objectInfoDirectory: URL?
    /// The history pages being read, and how long the latest took (`commitGraphWouldHelp`, `slowWalkAlone`).
    let walks = OSAllocatedUnfairLock(initialState: HistoryWalks())
}
