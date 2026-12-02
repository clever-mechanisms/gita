import AppKit
import GitaCore

extension RepositorySheetLauncher {
    init(model: AppModel, coordinator: ReviewSheetCoordinator, window: NSWindow) {
        self.init(model: model, coordinator: coordinator, window: window) { git in
            RebaseMergePreview(service: SpeculativeGitService(gitService: git))
        }
    }
}

extension SettingsWindowController {
    static let shared = SettingsWindowController()
    /// True once `shared` exists (refreshing a Settings window that was never opened needs no controller).
    private(set) static var isCreated = false
    /// The shell's hooks for `shared`: the app delegate sets them at launch, before Settings first opens.
    static var appHooks = SettingsAppHooks()
    convenience init() {
        self.init(environment: SettingsEnvironment(app: Self.appHooks))
        Self.isCreated = true
    }

    convenience init(environment: SettingsEnvironment) {
        self.init(environment: environment) { AboutSettingsPane(environment: $0) }
    }
}

extension AgentsPaneView {
    convenience init(frame: NSRect = .zero, choices: AgentsPaneChoices = .shared) {
        self.init(frame: frame, choices: choices, folderActions: OpenIn.folderButtons)
    }
}

extension RebaseMergePreview: MergePreviewProviding {}
