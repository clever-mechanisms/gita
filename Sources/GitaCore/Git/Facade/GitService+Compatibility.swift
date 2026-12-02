import Foundation

// periphery:ignore - Public GitService entry points retained for existing clients of GitaCore.
extension GitService {
    public static let slowStatus = GitWorkingTreeService.slowStatus

    /// Reads the lines of `path` at `revision` (or the working tree when `revision` is nil).
    public func blameLines(path: String, revision: String? = nil) async throws -> [String] {
        try await historyService.blameLines(path: path, revision: revision)
    }

    /// Probes whether `git-lfs` is available via `git lfs version`.
    public func lfsAvailability() async throws -> LFSAvailability {
        try await lfs.lfsAvailability()
    }

    /// Parses tracked patterns from `git lfs track`, stopping before `"Listing excluded patterns"`.
    public static func parseTrackedPatterns(_ output: String) -> [LFSPattern] {
        GitLFSService.parseTrackedPatterns(output)
    }

    /// Parses output of `git lfs ls-files -l`, e.g. `<64-hex-oid> * path/to/file.bin` or `<oid> - path/to/file.bin`.
    public static func parseLFSFiles(_ output: String) -> [LFSFileEntry] {
        GitLFSService.parseLFSFiles(output)
    }

    /// Parses JSON output of `git lfs locks --verify --json` (`{"ours":[...],"theirs":[...]}`) or plain `[...]`.
    public static func parseLFSLocksJSON(_ data: Data) throws -> [LFSLockEntry] {
        try GitLFSService.parseLFSLocksJSON(data)
    }

    /// Fallback parser for tabular `git lfs locks` output (`path\towner\tID:123`).
    public static func parseLFSLocksText(_ output: String) -> [LFSLockEntry] {
        GitLFSService.parseLFSLocksText(output)
    }

    /// Measures regular-file bytes inside `directory` (skipping symlinks and honouring cancellation).
    public static func directoryByteSize(at directory: URL, fileManager: FileManager = .default) -> Int64 {
        GitLFSService.directoryByteSize(at: directory, fileManager: fileManager)
    }

    /// Parses the NUL-delimited output of `git log -1 --no-show-signature --format=%G?%x00%GS%x00%GK%x00%GF`.
    public static func parseCommitSignature(_ data: Data) -> CommitSignatureInfo {
        GitSigningService.parseCommitSignature(data)
    }

    /// Parses `git config --file .gitmodules --null --list` output keyed by submodule path.
    public static func parseGitmodulesConfig(_ data: Data) -> [String: GitmoduleConfigEntry] {
        GitSubmodulesService.parseGitmodulesConfig(data)
    }

    /// Parses `git submodule status` lines combined with `.gitmodules` metadata.
    public static func parseSubmoduleStatus(
        _ output: String,
        metadata: [String: GitmoduleConfigEntry] = [:]
    ) -> [GitSubmodule] {
        GitSubmodulesService.parseSubmoduleStatus(output, metadata: metadata)
    }
}

// periphery:ignore - ModelGitCachesTests drives history and status timing through this facade.
extension GitService {
    var statusReads: Int {
        get { workingTree.statusReads }
        set { workingTree.statusReads = newValue }
    }

    func startWalk(_ start: ContinuousClock.Instant) async {
        await historyService.startWalk(start)
    }

    func noteWalk(_ duration: Duration, start: ContinuousClock.Instant? = nil) async {
        await historyService.noteWalk(duration, start: start)
    }
}
