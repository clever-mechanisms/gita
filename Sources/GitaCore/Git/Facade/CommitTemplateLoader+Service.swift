import Foundation

extension CommitTemplateLoader {
    /// Loads the active template for `service`, stripping comment lines safely. Returns nil when no template exists.
    public static func load(
        service: GitService,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) async -> CommitTemplateResult? {
        guard let root = try? await service.repositoryRoot() else { return nil }
        let settings = await service.commitTemplateSettings()
        guard
            let resolved = resolveTemplateURL(
                configuredPath: settings.path,
                repositoryRoot: root,
                homeDirectory: homeDirectory
            )
        else { return nil }
        return readTemplateSafely(
            at: resolved.url,
            isConfiguredPath: resolved.isConfigured,
            commentChar: settings.commentChar
        )
    }
}
