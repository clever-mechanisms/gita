import Foundation

extension GitService {
    public func resetPreview(to commitID: String) async throws -> GitResetPreview {
        try await reset.resetPreview(to: commitID)
    }

    public func reset(_ expected: GitResetPreview, mode: GitResetMode) async throws {
        try await reset.reset(expected, mode: mode)
    }
}
