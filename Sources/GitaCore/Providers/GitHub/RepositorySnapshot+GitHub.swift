import Foundation

public typealias RepositorySnapshot = GitRepositorySnapshot<GitHubRemote>

extension RepositorySnapshot {
    public var github: GitHubRemote? {
        get { hostedRemotes.primary }
        set { hostedRemotes.primary = newValue }
    }

    public var githubRemotes: Set<String> {
        get { hostedRemotes.names }
        set { hostedRemotes.names = newValue }
    }
}

extension GitService {
    /// Reads repository, history and working-tree state. When status is slower than history, `early`
    /// receives a preview as soon as the history page is available.
    public func snapshot(
        limit: Int = 500, scope: HistoryScope = .all,
        early: (@Sendable (RepositorySnapshot) async -> Void)? = nil
    ) async throws -> RepositorySnapshot {
        let resolver = GitHubRemoteResolver(runner: runner)
        return try await snapshots.readSnapshot(
            limit: limit, scope: scope, early: early, resolveRemotes: resolver.resolveAll)
    }
}
