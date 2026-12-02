import Foundation

/// Working-tree hunk and line discard: reverses reviewed changes on disk after checking that diff bytes match.
extension GitWorkingTreeService {
    func discardHunk(
        path: String, expectedDiff: String, hunkIndex: Int, options: DiffOptions = .standard
    ) async throws {
        try await queries.executor.mutate { _ in
            let document = try await self.validatedDiffDocument(
                path: path, staged: false, expectedDiff: expectedDiff, stagedBase: nil, options: options)
            guard let hunk = document.hunks.first(where: { $0.index == hunkIndex }), !hunk.patch.isEmpty else {
                throw GitError.unsupportedHunk
            }
            try await self.applyPatch(
                Data(hunk.patch.utf8), cached: false, reverse: true, unidiffZero: options.context == 0)
        }
    }

    func discardLines(
        path: String, expectedDiff: String, selectedRows: IndexSet, options: DiffOptions = .standard
    ) async throws {
        try await queries.executor.mutate { _ in
            let document = try await self.validatedDiffDocument(
                path: path, staged: false, expectedDiff: expectedDiff, stagedBase: nil, options: options)
            guard let patch = UnifiedDiff.patch(document: document, selecting: selectedRows, mode: .discard) else {
                throw GitError.unsupportedHunk
            }
            try await self.applyPatch(
                Data(patch.utf8), cached: false, reverse: true, unidiffZero: options.context == 0)
        }
    }
}
