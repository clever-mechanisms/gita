import Foundation

extension GitService {
    public func tree(commit: String, path: String = "") async throws -> [TreeEntry] {
        try await object.tree(commit: commit, path: path)
    }

    /// The file's text in `commit`, plus the exact byte count when the blob contains NUL bytes.
    public func fileBlob(
        commit: String, path: String
    ) async throws -> (text: String, binaryByteCount: Int64?) {
        try await object.fileBlob(commit: commit, path: path)
    }

    /// Extracts valid, non-zero old/new blob object IDs from a diff's `index <old>..<new>` header when present.
    public static func binaryObjectIDs(in diffText: String) -> (old: String?, new: String?) {
        GitObjectService.binaryObjectIDs(in: diffText)
    }

    /// Resolves old and new blob byte counts from a binary diff's `index <old>..<new>` header when present.
    public func binaryObjectSizes(in diffText: String) async -> (old: Int64?, new: Int64?) {
        await object.binaryObjectSizes(in: diffText)
    }

    /// Loads raw bytes (up to `maxBytes` per side) and exact byte counts for both sides of a binary diff.
    /// Falls back to reading `fileURL` on disk for the new side when the diff is not a deletion and the new object
    /// is not stored in the Git object database (unstaged or untracked working-tree files).
    public func binaryDiffData(
        in diffText: String, fileURL: URL?, maxBytes: Int
    ) async -> BinaryDiffPayload {
        await object.binaryDiffData(in: diffText, fileURL: fileURL, maxBytes: maxBytes)
    }

    /// The file's exact bytes in `commit` (Save As… or bounded preview when `maxBytes` is supplied).
    public func fileData(commit: String, path: String, maxBytes: Int? = nil) async throws -> Data {
        try await object.fileData(commit: commit, path: path, maxBytes: maxBytes)
    }

    /// The file's exact staged bytes from index stage 0 (`:0:<path>`).
    public func indexFileData(path: String, maxBytes: Int? = nil) async throws -> Data {
        try await object.indexFileData(path: path, maxBytes: maxBytes)
    }

    public func commitDetails(ref: String) async throws -> CommitDetails {
        try await object.commitDetails(ref: ref)
    }
}
