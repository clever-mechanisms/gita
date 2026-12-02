import Foundation
import GitaCore
import GitaIdentity

extension AlertPresenter: ModelErrorReporting {}

extension AppModel {
    convenience init(
        defaults: UserDefaults = Preference.store, providers: ProviderService = ProviderService(),
        alerts: AlertPresenter = .shared, dependencies: AppModelDependencies = .standard
    ) {
        self.init(defaults: defaults, providers: providers, errorReporter: alerts, dependencies: dependencies)
    }
}

extension AppModelDependencies {
    init(
        vercelActions: VercelActionService,
        lookUpAvatars: @escaping @MainActor (URL, GitHubRemote?, ProviderService) -> Void,
        notifyProvider: @escaping @MainActor (ProviderNotificationDestination) async -> Void,
        notifyVercelAlert: @escaping @MainActor (VercelSignals.Alert, URL, URL?) async -> Void,
        openCommitDraft: @escaping @MainActor (URL, URL) throws -> CommitMessageDraft
    ) {
        self.init(
            vercelActions: vercelActions, lookUpAvatars: lookUpAvatars,
            makeProviderEvents: { viewerLogin in
                let tracker = ProviderNotificationTracker(viewerLogin: viewerLogin)
                return ModelProviderEvents(
                    reset: tracker.reset,
                    observe: { report, snapshot, started in
                        let events = tracker.observe(report, snapshot: snapshot, scanStartedAt: started)
                        guard !events.isEmpty else { return }
                        Task { for event in events { await notifyProvider(event) } }
                    })
            },
            notifyVercelAlert: notifyVercelAlert, openCommitDraft: openCommitDraft,
            rolloutTitle: VercelSignalText.rolloutVerb, deploymentTitle: VercelActions.actionTitle,
            alertTypeTitle: VercelSignalText.alertType,
            commandLineRepository: { AppIdentity.commandLineRepository(in: CommandLine.arguments) })
    }

    static var standard: Self {
        Self(
            vercelActions: VercelActionService(),
            lookUpAvatars: { AvatarStore.shared.lookUp(root: $0, remote: $1, service: $2) },
            notifyProvider: { await NotificationService.shared.send($0) },
            notifyVercelAlert: { alert, repository, dashboard in
                await NotificationService.shared.send(vercelAlert: alert, repository: repository, dashboard: dashboard)
            },
            openCommitDraft: { try CommitMessageDraft.open(root: $0, gitDirectory: $1) })
    }
}
