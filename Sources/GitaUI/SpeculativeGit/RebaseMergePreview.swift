import AppKit
import GitaCore

@MainActor
final class RebaseMergePreview {
    private let service: SpeculativeGitService
    private let presenter: SpeculativePreviewPresenter
    private let riskBadge = ConflictRiskBadgeView()
    private var lastPlan: (onto: String, steps: [GitRebaseStep])?

    var badge: NSView { riskBadge }
    var onOpen: (() -> Void)? {
        get { riskBadge.onPress }
        set { riskBadge.onPress = newValue }
    }

    init(service: SpeculativeGitService) {
        self.service = service
        presenter = SpeculativePreviewPresenter(service: service)
        presenter.onChange = { [weak self] in
            guard let self else { return }
            riskBadge.badgeState = Self.badgeState(for: presenter.state)
        }
    }

    func update(onto: String, steps: [GitRebaseStep]) {
        if let lastPlan, lastPlan.onto == onto,
            lastPlan.steps.elementsEqual(steps, by: { $0.commitID == $1.commitID && $0.action == $1.action })
        {
            return
        }
        lastPlan = (onto, steps)
        presenter.simulate(
            { [service] in .rebase(try await service.simulateRebase(onto: onto, steps: steps)) },
            debounce: .milliseconds(250))
    }

    func cancel() {
        guard lastPlan != nil else { return }
        lastPlan = nil
        presenter.cancel()
    }

    func present(on window: NSWindow, onto: String, steps: [GitRebaseStep]) {
        let panel = SpeculativeGitFacade.rebasePreview(service: service, onto: onto, steps: steps)
        SpeculativeGitFacade.presentPreview(panel, on: window)
    }

    private static func badgeState(for state: SpeculationState<SpeculativePreviewContent>) -> ConflictBadgeState {
        switch state {
        case .idle: return .idle
        case .loading: return .checking
        case .failed(let message): return .unavailable(message)
        case .loaded(.rebase(let result)):
            switch result.overallRisk {
            case .clean: return .clean
            case .warning:
                let warnings = result.steps.filter { $0.outcome.risk == .warning }
                let detail = warnings.first?.outcome.descriptionText ?? ConflictRiskLevel.warning.title
                return .warning(count: max(1, warnings.count), detail: detail)
            case .conflict:
                return .conflict(
                    count: max(result.conflictingFiles.count, result.conflictingStepCount),
                    files: result.conflictingFiles)
            }
        case .loaded: return .clean
        }
    }
}
