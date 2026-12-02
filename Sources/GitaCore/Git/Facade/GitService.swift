import Foundation

/// Source-compatible entry points for the services sharing one checkout and mutation gate.
public actor GitService {
    public typealias AmendCommit = GitAmendCommit
    public typealias TrackingGuess = GitTrackingGuess
    public static let slowWalk = GitHistoryService.slowWalk

    public let root: URL
    let runner: any CommandRunning

    public init(root: URL, runner: any CommandRunning = CommandRunner()) {
        self.root = root.standardizedFileURL
        self.runner = runner
    }

    private(set) lazy var executor = GitExecutor(standardizedRoot: root, runner: runner)
    private(set) lazy var queries = GitRepositoryQueries(executor: executor)
    var inspection: GitOperationInspection { GitOperationInspection(queries: queries) }
    var object: GitObjectService { GitObjectService(queries: queries) }
    var lfs: GitLFSService { GitLFSService(queries: queries) }
    var submodules: GitSubmodulesService { GitSubmodulesService(executor: executor) }
    var signing: GitSigningService { GitSigningService(queries: queries) }
    var patches: GitPatchesService { GitPatchesService(queries: queries) }
    var reset: GitResetService { GitResetService(queries: queries) }
    var rebase: GitRebaseService { GitRebaseService(queries: queries, inspection: inspection) }
    var conflict: GitConflictService { GitConflictService(executor: executor, inspection: inspection) }
    var bisect: GitBisectService { GitBisectService(queries: queries, inspection: inspection) }
    var reference: GitReferenceService { GitReferenceService(queries: queries, inspection: inspection) }
    var stashes: GitStashesService { GitStashesService(queries: queries, inspection: inspection) }
    var cleanup: GitCleanupService { GitCleanupService(queries: queries, inspection: inspection) }
    private(set) lazy var workingTree = GitWorkingTreeService(queries: queries, object: object, inspection: inspection)
    var operation: GitOperationService {
        GitOperationService(queries: queries, object: object, inspection: inspection, rebase: rebase)
    }
    var stacks: GitStacksService { GitStacksService(queries: queries, cleanup: cleanup, inspection: inspection) }
    private(set) lazy var historyService = GitHistoryService(queries: queries, object: object, workingTree: workingTree)
    var reflog: GitReflogService { GitReflogService(queries: queries, workingTree: workingTree) }
    var remotes: GitRemoteService { GitRemoteService(queries: queries, inspection: inspection, operation: operation) }
    private(set) lazy var snapshots = GitSnapshotService(
        queries: queries, historyService: historyService, remotes: remotes, workingTree: workingTree)

    func repositoryRoot() async throws -> URL { try await executor.repositoryRoot() }

    func mutate<T: Sendable>(_ operation: @escaping @Sendable (isolated GitService) async throws -> T) async throws -> T
    {
        try await executor.mutate { _ in try await operation(self) }
    }
}
