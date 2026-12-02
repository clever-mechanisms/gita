import Foundation

extension GitService {
    /// Reads signature verification status, signer, key ID, and fingerprint for `ref`.
    /// Passes `--no-show-signature` so a user's `log.showSignature=true` does not prepend prose lines.
    public func commitSignature(for ref: String) async throws -> CommitSignatureInfo {
        try await signing.commitSignature(for: ref)
    }

    /// Reads effective and repo-local commit signing configuration.
    public func signingConfig() async throws -> CommitSigningConfig {
        try await signing.signingConfig()
    }

    /// Sets repo-local `commit.gpgsign` explicitly on user request.
    public func setLocalCommitSigning(_ enabled: Bool) async throws {
        try await signing.setLocalCommitSigning(enabled)
    }

    /// Reads `commit.template` (path-expanded by Git) and `core.commentChar`.
    public func commitTemplateSettings() async -> (path: String?, commentChar: String) {
        await signing.commitTemplateSettings()
    }

    /// Reads a concise `--stat` summary for staged changes without running external diff/textconv drivers.
    public func stagedDiffStat() async throws -> String {
        try await signing.stagedDiffStat()
    }
}
