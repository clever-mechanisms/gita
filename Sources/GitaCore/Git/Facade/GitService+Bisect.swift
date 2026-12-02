import Foundation

extension GitService {
    /// Reads the current bisect state (`.inactive`, `.active`, or `.finished`).
    /// Pass `gitDirectory` when already known (e.g. via `GitDirectoryLocator`) so inactive repos pay zero spawns.
    public func bisectState(gitDirectory knownDirectory: URL? = nil) async throws -> BisectState {
        try await bisect.bisectState(gitDirectory: knownDirectory)
    }

    /// Starts a new bisect session between `bad` and `good` commits.
    public func bisectStart(bad: String, good: String) async throws -> BisectState {
        try await bisect.bisectStart(bad: bad, good: good)
    }

    /// Marks the current (or specified) commit as good (or active custom good term) during an active bisect.
    public func bisectGood(commit: String? = nil) async throws -> BisectState {
        try await bisect.bisectGood(commit: commit)
    }

    /// Marks the current (or specified) commit as bad (or active custom bad term) during an active bisect.
    public func bisectBad(commit: String? = nil) async throws -> BisectState {
        try await bisect.bisectBad(commit: commit)
    }

    /// Skips the current (or specified) untestable commit during an active bisect.
    public func bisectSkip(commit: String? = nil) async throws -> BisectState {
        try await bisect.bisectSkip(commit: commit)
    }

    /// Ends the bisect session and returns HEAD to the branch or commit where bisect started.
    public func bisectReset() async throws -> BisectState {
        try await bisect.bisectReset()
    }
}
