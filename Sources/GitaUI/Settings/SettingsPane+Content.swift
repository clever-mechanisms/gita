import AppKit

/// Deep-link targets inside a Settings pane.
enum SettingsAnchor: Hashable {
    case remoteUpdates
    case performance
}

extension SettingsPane {
    @MainActor func makeContent(
        _ environment: SettingsEnvironment, about: (SettingsEnvironment) -> SettingsPaneContent
    ) -> SettingsPaneContent {
        switch self {
        case .general: GeneralSettingsPane(environment: environment)
        case .appearance: AppearanceSettingsPane(environment: environment)
        case .history: HistorySettingsPane(environment: environment)
        case .git: GitSettingsPane(environment: environment)
        case .customActions: CustomActionsSettingsPane(environment: environment)
        case .externalTools: ExternalToolsSettingsPane(environment: environment)
        case .integrations: IntegrationsSettingsPane(environment: environment)
        case .agents: AgentsSettingsPane(environment: environment)
        case .shortcuts: ShortcutsSettingsPane(environment: environment)
        case .notifications: NotificationSettingsPane(environment: environment)
        case .menuBar: MenuBarSettingsPane(environment: environment)
        case .about: about(environment)
        }
    }
}
