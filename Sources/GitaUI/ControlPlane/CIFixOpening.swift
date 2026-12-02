import AppKit
import GitaCore

/// Something up a view's responder chain that launches the CI Fix sheet for a failed GitHub Actions workflow run.
@MainActor
protocol CIFixOpening: AnyObject {
    func openCIFix(run: WorkflowRunDetail, job: WorkflowJob?, step: WorkflowStep?, repository: String?)
}

extension NSResponder {
    var ciFixOpener: (any CIFixOpening)? {
        sequence(first: self, next: \.nextResponder).lazy.compactMap { $0 as? any CIFixOpening }.first
    }
}

extension PartsButton {
    static func fixWorkflow(
        _ run: WorkflowRunDetail, job: WorkflowJob? = nil, step: WorkflowStep? = nil,
        repository: String? = nil, from source: NSView
    ) -> PartsButton {
        let title = String(localized: "Fix with Agent…")
        let button = Self.quiet(title, symbol: "sparkles") { [weak source] in
            source?.ciFixOpener?.openCIFix(run: run, job: job, step: step, repository: repository)
        }
        button.toolTip = title
        button.setAccessibilityLabel(title)
        return button
    }
}
