import Foundation

extension GitService {
    public func lineHistory(range: LineRangeSpec, limit: Int = 100) async throws -> [LineHistoryEntry] {
        try await historyService.lineHistory(range: range, limit: limit)
    }

    /// The first `limit` commits by this author (matched by email when both sides have one, else by name) across
    /// `scope`, with author-only graph links. Read-only; the commit graph is walked up to 250,000 commits deep.
    public func authorHistory(
        name: String, email: String, scope: HistoryScope = .all, limit: Int = 500
    ) async throws -> AuthorHistory {
        try await historyService.authorHistory(name: name, email: email, scope: scope, limit: limit)
    }

    /// The repository's configured `user.name` and `user.email`, when either is set.
    public func configuredAuthor() async -> (name: String, email: String)? {
        await historyService.configuredAuthor()
    }

    /// Top authors across the repository's recent history (read-only), ordered by commit count descending.
    public func topAuthors(limit: Int = 12, scope: HistoryScope = .all) async throws -> [AuthorSummary] {
        try await historyService.topAuthors(limit: limit, scope: scope)
    }

    /// Runs `git blame --porcelain --incremental -w -M -C`, streaming hunks into `document` as Git emits them.
    public func blame(
        path: String,
        revision: String? = nil,
        timeoutSeconds: TimeInterval = CommandRequest.defaultTimeout,
        onProgress: (@Sendable (BlameDocument) async -> Void)? = nil
    ) async throws -> BlameDocument {
        try await historyService.blame(
            path: path, revision: revision, timeoutSeconds: timeoutSeconds, onProgress: onProgress)
    }

    /// Up to `limit` unique recent commit subjects authored by the repository's configured `user.email`.
    public func recentCommitMessages(limit: Int = 10) async throws -> [RecentCommitMessage] {
        try await historyService.recentCommitMessages(limit: limit)
    }

    /// Squash commit → the tip of the branch it squashed, for HEAD's line and the default branch's line.
    public func squashMerges() async throws -> [String: String] {
        try await historyService.squashMerges()
    }

    /// A page of the history. A page right after the previous one continues that walk (`HistoryStream`).
    public func history(limit: Int, skip: Int, scope: HistoryScope = .all) async throws -> [GitCommit] {
        try await historyService.history(limit: limit, skip: skip, scope: scope)
    }

    /// Page the ancestry of the exact reviewed commit, including every merge
    /// parent. A moving branch or tag cannot change this view's starting point.
    public func history(from commitID: String, limit: Int, skip: Int) async throws -> [GitCommit] {
        try await historyService.history(from: commitID, limit: limit, skip: skip)
    }

    /// Commits reachable from `head` but not from `base` (`git rev-list --count base..head`); nil when either is not
    /// in local history. Read-only.
    public func commitCount(from base: String, to head: String) async -> Int? {
        await historyService.commitCount(from: base, to: head)
    }

    /// Asymmetric commit distance (`behind` on base's side, `ahead` on head's side) via `rev-list --left-right`.
    public func commitDistance(from base: String, to head: String) async -> CommitDistance? {
        await historyService.commitDistance(from: base, to: head)
    }

    public func compareFiles(base: String, head: String) async throws -> [FileChange] {
        try await historyService.compareFiles(base: base, head: head)
    }

    public func compareDiff(
        base: String, head: String, path: String?, options: DiffOptions = .standard
    ) async throws -> String {
        try await historyService.compareDiff(base: base, head: head, path: path, options: options)
    }

    public func searchHistory(
        query: String, field: HistorySearchField, limit: Int = 500, skip: Int = 0, scope: HistoryScope = .all
    ) async throws -> [GitCommit] {
        try await historyService.searchHistory(query: query, field: field, limit: limit, skip: skip, scope: scope)
    }

    /// Whether a history walk has taken `slowWalk` so far and is all that is still being read: no status read runs
    /// beside it. Then the walk is what the window waits for, and a build started now serves the pages after it
    /// (Linux without a graph: status 0.3 s, the walk 6.6 s). While a status runs longer than the walk (a stale index
    /// re-hashed: LLVM, 16 s against 3.5 s), the build would only compete with it for the disk, and waits for the
    /// read to end.
    public func slowWalkAlone(now: ContinuousClock.Instant = .now) -> Bool {
        historyService.slowWalkAlone(now: now)
    }

    /// Whether the last history walk was slow, or the one still running already is, and Git would read a
    /// commit-graph here if there were one.
    public func commitGraphWouldHelp() async -> Bool {
        await historyService.commitGraphWouldHelp()
    }

    /// Writes the commit-graph of every reachable commit (`git commit-graph write --reachable`), from local objects
    /// only, at utility priority (`CommandRequest.upkeep`): it yields to the reads the window waits for. The
    /// walks that follow reduce their tips again (`walkRevisions`).
    public func buildCommitGraph() async throws {
        try await historyService.buildCommitGraph()
    }

    /// Searches commit history lightly (`--name-only`, no full patches up front) so large lockfiles never blow limits.
    public func searchCode(_ query: PickaxeQuery) async throws -> [PickaxeMatch] {
        try await historyService.searchCode(query)
    }

    /// Loads one matched file's diff on demand for a pickaxe search result.
    public func pickaxeFileDiff(commitID: String, path: String?) async throws -> String {
        try await historyService.pickaxeFileDiff(commitID: commitID, path: path)
    }
}
