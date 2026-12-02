import AppKit
import GitaCore

extension RepositorySheetLauncher {
    init(model: AppModel, coordinator: ReviewSheetCoordinator, window: NSWindow) {
        self.init(model: model, coordinator: coordinator, window: window) { git in
            RebaseMergePreview(service: SpeculativeGitService(gitService: git))
        }
    }
}

extension RebaseMergePreview: MergePreviewProviding {}
