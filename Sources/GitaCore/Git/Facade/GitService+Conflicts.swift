import Foundation

extension GitService {
    public func conflict(path: String) async throws -> ConflictDocument {
        try await conflict.conflict(path: path)
    }

    /// A version's bytes as Git stores them, to preview a file that is not text (an image); at most 8 MiB.
    public func conflictVersionData(_ version: ConflictVersion) async throws -> Data {
        try await conflict.conflictVersionData(version)
    }

    public func resolveConflict(_ expected: ConflictDocument, resolution: ConflictResolution) async throws {
        try await conflict.resolveConflict(expected, resolution: resolution)
    }

    public func reopenConflict(path: String, expected: GitOperationState) async throws {
        try await conflict.reopenConflict(path: path, expected: expected)
    }
}
