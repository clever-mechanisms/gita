import Foundation

extension GitService {
    /// Creates a commit. With `expectedHead`, rewrites that commit (`git commit --amend`) instead: staged changes
    /// are included, and a message-only rewrite is allowed. Refuses when HEAD has moved.
    public func commit(message: String, amending expectedHead: String? = nil) async throws {
        try await workingTree.commit(message: message, amending: expectedHead)
    }

    /// A local branch is switched to. A remote-tracking branch checks out the local branch of the same name when
    /// that already points at the remote commit, or when the local branch can fast-forward there (it tracks that
    /// remote, or it tracks nothing). A local branch that tracks the remote but has moved on is switched to without
    /// moving. An unrelated local branch of the same name leaves HEAD detached at the remote commit. With no local
    /// branch, the tracking branch is created. Anything else is checked out detached.
    public func checkout(ref: String) async throws {
        try await workingTree.checkout(ref: ref)
    }

    /// Checks out the local branch of the same name as `remoteRef` and fast-forwards it onto that commit.
    public func advanceLocalBranch(to remoteRef: String) async throws {
        try await workingTree.advanceLocalBranch(to: remoteRef)
    }

    /// Creates `name` at `startPoint` (HEAD when nil) and switches to it.
    public func createBranch(name: String, from startPoint: String? = nil) async throws {
        try await workingTree.createBranch(name: name, from: startPoint)
    }

    public func addWorktree(path: URL, branch: String) async throws {
        try await workingTree.addWorktree(path: path, branch: branch)
    }

    /// Git refuses the main worktree, dirty trees, locked trees, and untracked files. Removal is never forced.
    public func removeWorktree(path: URL) async throws {
        try await workingTree.removeWorktree(path: path)
    }

    public func stash(message: String) async throws {
        try await workingTree.stash(message: message)
    }

    public func applyStash(ref: String, expectedCommitID: String? = nil) async throws {
        try await workingTree.applyStash(ref: ref, expectedCommitID: expectedCommitID)
    }

    /// Whether the last status read was slow, no refresh ran recently and no other Git process holds the index.
    public func indexRefreshWouldHelp(now: ContinuousClock.Instant = .now) -> Bool {
        workingTree.indexRefreshWouldHelp(now: now)
    }

    /// `git update-index -q --refresh`, after the app's own queued writes; a held index lock makes it a no-op. The
    /// repository's fsmonitor hook stays off, as for every read the app starts on its own, and so do its hooks
    /// (`post-index-change`): this upkeep is the app's, not something the user did.
    public func refreshIndex() async throws {
        try await workingTree.refreshIndex()
    }

    /// Reverts one unstaged hunk in the working tree. Fails with `staleDiff` when the file changed since the diff
    /// was read, or `unsupportedHunk` for untracked, binary, whitespace-ignored, or invalid hunks.
    public func discardHunk(
        path: String, expectedDiff: String, hunkIndex: Int, options: DiffOptions = .standard
    ) async throws {
        try await workingTree.discardHunk(
            path: path, expectedDiff: expectedDiff, hunkIndex: hunkIndex, options: options)
    }

    /// Reverts only the selected unstaged diff lines in the working tree.
    public func discardLines(
        path: String, expectedDiff: String, selectedRows: IndexSet, options: DiffOptions = .standard
    ) async throws {
        try await workingTree.discardLines(
            path: path, expectedDiff: expectedDiff, selectedRows: selectedRows, options: options)
    }

    public func changedFiles(commit: String) async throws -> [FileChange] {
        try await workingTree.changedFiles(commit: commit)
    }

    /// `tracking` (from the last status) only chooses which diff to start alongside the tracked check, so the
    /// usual case costs one round trip instead of two; the check still decides which result is returned.
    public func diff(
        path: String?, staged: Bool = false, commit: String? = nil, stagedBase: String? = nil,
        tracking: TrackingGuess = .unknown, options: DiffOptions = .standard
    ) async throws -> String {
        try await workingTree.diff(
            path: path, staged: staged, commit: commit, stagedBase: stagedBase, tracking: tracking, options: options)
    }

    public func stage(paths: [String]) async throws {
        try await workingTree.stage(paths: paths)
    }

    /// A rename is unstaged as a whole: both its paths go back to `source` (or HEAD's index entries when nil).
    public func unstage(paths: [String], source: String? = nil) async throws {
        try await workingTree.unstage(paths: paths, source: source)
    }

    /// Throws away unstaged changes: tracked files go back to their staged content, untracked files are deleted.
    /// An intent-to-add entry (`git add -N`) has no staged content, so it is deleted like an untracked file.
    public func discard(paths: [String]) async throws {
        try await workingTree.discard(paths: paths)
    }

    /// Puts each path back to its content in `commit`, in the index and the working tree (Reset File to State at
    /// Commit); a path the commit does not have is removed.
    public func restore(paths: [String], from commit: String) async throws {
        try await workingTree.restore(paths: paths, from: commit)
    }

    /// Stages (or, with `staged`, unstages) one hunk of the reviewed diff. The diff must still be byte-identical
    /// and valid UTF-8: the patch is rebuilt from text, so other bytes could not reach the index unchanged.
    public func applyHunk(
        path: String, staged: Bool, expectedDiff: String, hunkIndex: Int, stagedBase: String? = nil,
        options: DiffOptions = .standard
    ) async throws {
        try await workingTree.applyHunk(
            path: path, staged: staged, expectedDiff: expectedDiff, hunkIndex: hunkIndex, stagedBase: stagedBase,
            options: options)
    }

    /// Stages (or, with `staged`, unstages) only the selected rows of a reviewed diff.
    public func applyLines(
        path: String, staged: Bool, expectedDiff: String, selectedRows: IndexSet, stagedBase: String? = nil,
        options: DiffOptions = .standard
    ) async throws {
        try await workingTree.applyLines(
            path: path, staged: staged, expectedDiff: expectedDiff, selectedRows: selectedRows, stagedBase: stagedBase,
            options: options)
    }

    func applyPatch(_ patch: Data, cached: Bool, reverse: Bool, unidiffZero: Bool = false) async throws {
        try await workingTree.applyPatch(patch, cached: cached, reverse: reverse, unidiffZero: unidiffZero)
    }

    /// Nil in a repository that has no commit yet.
    public func amendCommit() async throws -> AmendCommit? {
        try await workingTree.amendCommit()
    }

    /// Staged changes relative to `base` (HEAD's first parent or the empty tree when amending).
    public func stagedChanges(against base: String) async throws -> [FileChange] {
        try await workingTree.stagedChanges(against: base)
    }

    /// Restores the index entries for `paths` back to `HEAD` without touching the working tree.
    public func restoreStagedToHead(paths: [String]) async throws {
        try await workingTree.restoreStagedToHead(paths: paths)
    }
}
