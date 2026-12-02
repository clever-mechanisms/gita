import Foundation
import GitaSupport

/// The periodic repository snapshot: status, references, worktrees, stashes, operation state and a history page.
struct GitSnapshotService: Sendable {
    let queries: GitRepositoryQueries
    let historyService: GitHistoryService
    let remotes: GitRemoteService
    let workingTree: GitWorkingTreeService

    private static let snapshotLimit = 10_000

    /// `scope`: the sidebar's branch filters; references that no longer exist are dropped from it (the snapshot's
    /// `historyScope` is what was walked, for paging).
    ///
    /// The history walk depends only on the references, HEAD and ancestry metadata, so it starts as soon as those are
    /// read and runs while `git status` scans the working tree. In a large checkout status is the slower of the two:
    /// `early` then gets the history first, as a snapshot without working-tree changes, worktrees or stashes
    /// (`GitRepositorySnapshot.isPreview`), so the list can show before status ends. It is not called when status
    /// finishes first.
    func readSnapshot<Remote>(
        limit: Int = 500, scope: HistoryScope = .all,
        early: (@Sendable (GitRepositorySnapshot<Remote>) async -> Void)?,
        resolveRemotes: @Sendable (RemoteAddress?, [String: String]) async -> HostedRemotes<Remote>
    ) async throws -> GitRepositorySnapshot<Remote> {
        let maximum = min(max(limit, 1), Self.snapshotLimit)
        let repoRoot = try await queries.executor.repositoryRoot()
        return try await withThrowingTaskGroup(of: SnapshotPart.self) { group in
            group.addTask { .status(try await self.workingTree.timedStatus()) }
            async let worktreesRead = queries.executor.execute(["worktree", "list", "--porcelain", "-z"])
            async let stashesRead = queries.executor.execute([
                "stash", "list", "-n", "250", "--format=%gd%x00%H%x00%s", "-z",
            ])
            async let originRead = queries.executor.execute(["remote", "get-url", "origin"], allowFailure: true)
            let walk = try await historyWalk(limit: maximum, scope: scope, root: repoRoot)
            group.addTask {
                .history(try await self.historyService.cachedHistory(key: walk.key, commonDirectory: walk.common))
            }
            var status: CommandResult?
            var commits: [GitCommit] = []
            while let part = try await group.next() {
                switch part {
                case .status(let result): status = result
                case .history(let walked):
                    commits = walked
                    if status == nil, let early { await early(walk.preview(walked)) }
                }
            }
            // Both parts ran (a failure would have thrown).
            guard let status else { throw CancellationError() }
            let listings = try await (worktreesRead, stashesRead, originRead)
            return try await finish(
                walk, commits: commits, status: GitParsers.status(status.stdout), listings: listings,
                resolveRemotes: resolveRemotes)
        }
    }

    private enum SnapshotPart: Sendable {
        case status(CommandResult)
        case history([GitCommit])
    }

    /// The references, HEAD and Git folders a snapshot's history walk depends on, and what it walks.
    private func historyWalk(limit maximum: Int, scope: HistoryScope, root: URL) async throws -> SnapshotWalk {
        // Every ref is part of the fingerprint: --all history also sees stash and replace refs.
        async let referencesRead = queries.executor.execute(GitArguments.referenceList)
        async let headRead = queries.headCommit()
        async let directoriesRead = queries.gitDirectories()
        let (referenceList, walkedHead, directories) = try await (referencesRead, headRead, directoriesRead)
        let gitDirectory = URL(fileURLWithPath: directories.gitDirectory, isDirectory: true)
        workingTree.recordIndexDirectory(gitDirectory)
        let common = URL(fileURLWithPath: directories.commonDirectory, isDirectory: true).resolvingSymlinksInPath()
        let references = GitParsers.references(referenceList.stdout)
        let walked = scope.isAll ? scope : scope.restricted(to: Set(references.map(\.fullName)))
        let key = HistoryKey(
            head: walkedHead, references: referenceList.stdout, limit: maximum + 1,
            ancestryMetadata: AncestryMetadata.identity(commonDirectory: common), scope: walked)
        return SnapshotWalk(
            root: root, gitDirectory: gitDirectory, common: common, references: references, key: key,
            limit: maximum)
    }

    private func finish<Remote>(
        _ walk: SnapshotWalk, commits: [GitCommit], status: GitParsers.Status,
        listings: (worktrees: CommandResult, stashes: CommandResult, origin: CommandResult),
        resolveRemotes: @Sendable (RemoteAddress?, [String: String]) async -> HostedRemotes<Remote>
    ) async throws -> GitRepositorySnapshot<Remote> {
        let preferred = listings.origin.exitCode == 0 ? GitOutput.withoutTerminalLF(listings.origin.text) : ""
        var snapshot: GitRepositorySnapshot<Remote> = walk.preview(commits)
        snapshot.isPreview = false
        snapshot.branch = status.branch
        snapshot.head = status.head
        snapshot.ahead = status.ahead
        snapshot.behind = status.behind
        snapshot.changes = status.changes
        snapshot.worktrees = GitParsers.worktrees(listings.worktrees.stdout)
        snapshot.stashes = GitParsers.stashes(listings.stashes.stdout)
        let remote = try await snapshotRemoteURL(preferred: preferred, branch: status.branch)
        snapshot.remoteURL = remote.map(RemoteURLPolicy.displayURL)
        snapshot.remoteURLs = await remotes.remoteURLs()
        snapshot.hostedRemotes = await resolveRemotes(remote.flatMap(RemoteAddress.init), snapshot.remoteURLs)
        // HEAD moved between the walk and the status read: the page is not validated for this HEAD.
        snapshot.historyIdentity =
            status.head == walk.key.head ? await historyService.historyIdentity(for: walk.key) : nil
        snapshot.operation = try OperationStateReader.read(directory: walk.gitDirectory, head: status.head)
        return snapshot
    }

    /// `origin`'s URL, else the current branch's remote, else the only remote, as configured with `insteadOf`
    /// applied (`git remote get-url`, which reads configuration only). Not sanitized: the caller keeps the HTTPS
    /// login hint before making the display form.
    private func snapshotRemoteURL(preferred: String, branch: String?) async throws -> String? {
        if !preferred.isEmpty { return preferred }
        if let branch, let name = try await queries.configValue("branch." + branch + ".remote"), name != ".",
            let url = try await remoteGetURL(name)
        {
            return url
        }
        let names = try await queries.executor.execute(["remote"], outputLimit: 64 * 1_024).text.split(separator: "\n")
        guard names.count == 1 else { return nil }
        return try await remoteGetURL(String(names[0]))
    }

    /// One remote's URL with `insteadOf` applied; nil for a name that could be read as an option or a missing remote.
    private func remoteGetURL(_ name: String) async throws -> String? {
        guard !name.isEmpty, !name.hasPrefix("-"), name.utf8.count <= 256, !GitInput.containsControlCharacters(name)
        else { return nil }
        let result = try await queries.executor.execute(
            ["remote", "get-url", name], outputLimit: 64 * 1_024, allowFailure: true)
        let value = GitOutput.withoutTerminalLF(result.text)
        return result.exitCode == 0 && !value.isEmpty && !value.contains("\n") ? value : nil
    }
}

/// What one snapshot's history walk starts from.
private struct SnapshotWalk {
    var root: URL
    var gitDirectory: URL
    var common: URL
    var references: [GitReference]
    var key: HistoryKey
    var limit: Int

    /// The snapshot as far as the history goes: the current branch and HEAD as the references say, no working-tree
    /// changes, worktrees, stashes or remote yet.
    func preview<Remote>(_ commits: [GitCommit]) -> GitRepositorySnapshot<Remote> {
        let branch = references.first { $0.isCurrent && $0.kind == .branch }?.name
        return GitRepositorySnapshot(
            root: root, branch: branch, head: key.head, changes: [], commits: Array(commits.prefix(limit)),
            references: references, worktrees: [], stashes: [], remoteURL: nil, gitDirectory: gitDirectory,
            commonGitDirectory: common, hasMoreHistory: commits.count > limit,
            ancestryIdentity: key.ancestryMetadata + "|replacements:"
                + AncestryMetadata.replacementIdentity(key.references),
            operation: try? OperationStateReader.read(directory: gitDirectory, head: key.head), historyScope: key.scope,
            isPreview: true)
    }
}
