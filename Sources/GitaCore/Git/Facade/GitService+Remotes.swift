import Foundation

extension GitService {
    /// Read-only Tier 1 check of `remote` against `upstreams` and local remote-tracking `references`.
    public func checkRemote(
        _ remote: String, upstreams: [String: GitBranchUpstream], references: [GitReference],
        currentBranch: String?, now: Date = Date()
    ) async throws -> RemoteDelta {
        try await remotes.checkRemote(
            remote, upstreams: upstreams, references: references, currentBranch: currentBranch, now: now)
    }

    /// Tier 2 opt-in atomic background fetch of `remote` (`refs/remotes/*` only, never pruning or writing
    /// `FETCH_HEAD`).
    public func backgroundFetch(remote: String) async throws {
        try await remotes.backgroundFetch(remote: remote)
    }

    /// Pushes the current branch. With `force`, it replaces the remote branch only while that is still what was
    /// last fetched. A tip that was fetched but never part of this branch stays put
    /// (`--force-with-lease --force-if-includes`). An amend whose earlier reflog lines are gone leaves that tip
    /// only as the reflog's oldest prior value, which the includes check does not see; the lease still applies.
    public func push(force: Bool = false) async throws {
        try await remotes.push(force: force)
    }

    /// Fetches one remote, or every remote when `remote` is nil, pruning branches deleted there.
    public func fetch(remote: String?) async throws {
        try await remotes.fetch(remote: remote)
    }

    /// Brings a remote branch into the checked-out branch. A merge or rebase that stops on a conflict comes back as
    /// `.stopped`, like `merge(ref:mode:)`; with `autostash`, the local changes come back when it finishes.
    @discardableResult
    public func pull(_ request: GitPullRequest) async throws -> GitOperationOutcome {
        try await remotes.pull(request)
    }

    /// Pushes a local branch to a remote branch. A branch without an upstream tracks its destination from then on.
    public func push(_ request: GitPushRequest) async throws {
        try await remotes.push(request)
    }

    /// Every local branch's upstream on a configured remote, by branch name.
    public func branchUpstreams() async throws -> [String: GitBranchUpstream] {
        try await remotes.branchUpstreams()
    }

    public func remoteDetails() async throws -> [GitRemoteDetails] {
        try await remotes.remoteDetails()
    }

    public func addRemote(name: String, url: String) async throws {
        try await remotes.addRemote(name: name, url: url)
    }

    public func setRemoteURL(_ expected: GitRemoteDetails, url: String) async throws {
        try await remotes.setRemoteURL(expected, url: url)
    }

    public func renameRemote(_ expected: GitRemoteDetails, to name: String) async throws {
        try await remotes.renameRemote(expected, to: name)
    }

    public func removeRemote(_ expected: GitRemoteDetails) async throws {
        try await remotes.removeRemote(expected)
    }

    public func fetchRemote(_ expected: GitRemoteDetails) async throws {
        try await remotes.fetchRemote(expected)
    }

    /// One remote's configured URL, sanitized like the snapshot's `remoteURL` (a read-only `git config`); nil when
    /// unset.
    public func remoteURL(named name: String) async -> String? {
        await remotes.remoteURL(named: name)
    }

    /// The default remote's URL for this checkout (the current branch's remote, else `origin`), with `insteadOf`
    /// applied. `ls-remote --get-url` only reads configuration; it never contacts the remote. Nil without a remote.
    public func defaultRemoteURL() async -> String? {
        await remotes.defaultRemoteURL()
    }

    /// Every remote's configured fetch URL by name (with `insteadOf` applied), from one read-only `git remote -v`;
    /// empty without remotes.
    public func remoteURLs() async -> [String: String] {
        await remotes.remoteURLs()
    }
}
