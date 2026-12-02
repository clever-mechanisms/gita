import AppKit
import GitaCore

extension ProviderCardActions {
    static let standard = Self(
        fixWorkflow: { run, job, repository, source in
            PartsButton.fixWorkflow(run, job: job, repository: repository, from: source)
        },
        visualPreview: PartsButton.visualPreviewDiff)
}

extension ProviderDetailView {
    convenience init(item: ProviderItem, loader: @escaping ProviderDetailLoader) {
        self.init(item: item, actions: .standard, loader: loader)
    }
}

extension ProviderDisclosureRow {
    convenience init(item: ProviderItem, openURL: URL? = nil, zoomScale: CGFloat = 1) {
        self.init(item: item, openURL: openURL, zoomScale: zoomScale, actions: .standard)
    }
}

extension ProviderDisclosureList {
    convenience init(frame: NSRect = .zero, actions: ProviderCardActions = .standard) {
        self.init(actions: actions, frame: frame)
    }
}
