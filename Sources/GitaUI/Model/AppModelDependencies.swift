import Foundation
import GitaCore

@MainActor
protocol ModelErrorReporting {
    func showError(_ title: String, _ message: String)
}

/// One repository's provider notification baseline. Resets and observations run in publication order.
@MainActor
struct ModelProviderEvents {
    var reset: (ProviderKind?) -> Void
    var observe: (ProviderReport, RepositorySnapshot, Date) -> Void
}

@MainActor
struct AppModelDependencies {
    var vercelActions: VercelActionService
    var lookUpAvatars: @MainActor (URL, GitHubRemote?, ProviderService) -> Void
    var makeProviderEvents: (@escaping @MainActor () -> String?) -> ModelProviderEvents
    var notifyVercelAlert: @MainActor (VercelSignals.Alert, URL, URL?) async -> Void
    var openCommitDraft: @MainActor (URL, URL) throws -> CommitMessageDraft
    var rolloutTitle: (VercelActionService.RolloutAction) -> String
    var deploymentTitle: (VercelActionService.Action) -> String
    var alertTypeTitle: (String?) -> String
    var commandLineRepository: () -> URL?
}
