import Foundation

extension GitService {
    public func exportPatch(_ source: PatchExportSource) async throws -> Data {
        try await patches.exportPatch(source)
    }

    public func checkPatch(at patchURL: URL, threeWay: Bool = false) async throws -> PatchPreview {
        try await patches.checkPatch(at: patchURL, threeWay: threeWay)
    }

    /// Applies the bytes reviewed in the preview, or asks for a fresh preview if the file was replaced.
    public func applyPatch(
        _ preview: PatchPreview, options: PatchApplyOptions = PatchApplyOptions()
    ) async throws {
        try await patches.applyPatch(preview, options: options)
    }
}
