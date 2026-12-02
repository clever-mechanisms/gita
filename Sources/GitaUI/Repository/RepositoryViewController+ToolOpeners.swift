import AppKit
import GitaCore

extension RepositoryViewController: CIFixOpening {
    func openCIFix(run: WorkflowRunDetail, job: WorkflowJob?, step: WorkflowStep?, repository: String?) {
        guard let snapshot = model.snapshot else { return }
        let fallback = snapshot.github.map { remote in
            let prefix = "github:"
            return remote.sourceID.hasPrefix(prefix) ? String(remote.sourceID.dropFirst(prefix.count)) : remote.sourceID
        }
        guard let nameWithOwner = repository ?? fallback else { return }
        let sourceID = "github:" + nameWithOwner.lowercased()
        let account = GitHubAccountStore(defaults: model.defaults).use(for: sourceID)
        ControlPlaneFacade.shared.presentCIFixSheet(
            from: run, job: job, step: step, root: snapshot.root, repository: nameWithOwner, account: account,
            on: view.window)
    }
}

extension RepositoryViewController: ToolPageHost {
    var previewContext: VercelContext? { model.vercelContext }

    func showVisualPreview(_ pair: VisualPreviewPair) {
        openToolPage(.visualPreviewDiff(pair: pair, initialRoute: "/"))
    }
}
