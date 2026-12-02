import AppKit
import GitaCore

@MainActor
final class ExternalToolsSettingsPane: SettingsPaneContent {
    let tools: ExternalToolsSettingsView

    init(environment: SettingsEnvironment, detector: ExternalToolDetector = ExternalToolDetector()) {
        tools = ExternalToolsSettingsView(defaults: environment.defaults, detector: detector)
        super.init(environment: environment)
        tools.onLayoutChange = { [weak self] in self?.onLayoutChange?() }
        setGroups([tools])
    }

    override func didAppear() { tools.didAppear() }
    override func didDisappear() { tools.didDisappear() }
}
