import Foundation

extension GitService {
    /// Reads Git LFS status: tracked patterns, LFS files, optional remote file locks, and `.git/lfs` cache bytes.
    /// Measures the `.git/lfs` cache directory off-actor concurrently with the `git lfs` subprocess reads.
    public func lfsStatus(includeLocks: Bool = true) async throws -> LFSStatus {
        try await lfs.lfsStatus(includeLocks: includeLocks)
    }

    /// Acquires a Git LFS lock on `path` (`git lfs lock -- <path>`). Explicit user mutation only.
    public func lfsLock(path: String) async throws {
        try await lfs.lfsLock(path: path)
    }

    /// Releases a Git LFS lock on `path` (`git lfs unlock [--force] -- <path>`). Explicit user mutation only.
    public func lfsUnlock(path: String, force: Bool = false) async throws {
        try await lfs.lfsUnlock(path: path, force: force)
    }
}
