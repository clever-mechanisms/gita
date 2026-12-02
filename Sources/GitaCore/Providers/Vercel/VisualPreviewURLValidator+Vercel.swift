import Foundation

extension VisualPreviewURLValidator {
    public static func resolvePair(
        vercelContext: VercelContext?, previewDeployment: DeploymentDetail?
    ) -> VisualPreviewPair? {
        guard let context = vercelContext, let production = context.production, let detail = previewDeployment,
            production.deploymentID != detail.id
        else { return nil }
        let live =
            validatedHTTPSURL(production.primaryDomain)
            ?? production.domains.lazy.compactMap(validatedHTTPSURL).first ?? validatedHTTPSURL(production.url)
        let preview = previewURL(for: detail, in: context)
        guard let live, let preview, live != preview else { return nil }
        return VisualPreviewPair(
            productionURL: live, previewURL: preview,
            title: String(localized: "\(detail.projectName) · Visual comparison"))
    }
    private static func previewURL(for detail: DeploymentDetail, in context: VercelContext) -> URL? {
        let immutable = validatedHTTPSURL(detail.previewURL)
        if let branch = detail.branch, let host = immutable?.host?.lowercased(),
            context.branchPreviewTargets[branch] == host, let stable = validatedHTTPSURL(context.branchPreviews[branch])
        {
            return stable
        }
        return immutable ?? detail.aliases.lazy.compactMap(validatedHTTPSURL).first
    }
}
