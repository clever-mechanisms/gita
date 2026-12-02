import AppKit
import GitaCore

@MainActor
enum ProviderStatusLabel {
    static func pullRequestLabel(_ pr: PullRequestSummary) -> String {
        switch pr.lifecycle {
        case .merged:
            pr.mergedBy.map { String(localized: "#\(pr.number) merged · \($0)") }
                ?? String(localized: "#\(pr.number) merged")
        case .closed: String(localized: "#\(pr.number) closed")
        case .open, .unknown: openPullRequestLabel(pr)
        }
    }
    private static func openPullRequestLabel(_ pr: PullRequestSummary) -> String {
        if pr.isDraft { return String(localized: "#\(pr.number) draft") }
        return pr.author.map { String(localized: "#\(pr.number) open · \($0)") }
            ?? String(localized: "#\(pr.number) open")
    }
    static func pullRequestColor(_ pr: PullRequestSummary) -> NSColor {
        switch pr.lifecycle {
        case .merged: Theme.merged
        case .closed: Theme.secondaryText
        case .open, .unknown: pr.isDraft ? Theme.secondaryText : Theme.success
        }
    }
    /// The environment and its state in words ("Preview ready"): the history chip, lists and VoiceOver.
    static func deploymentDescription(_ item: ProviderItem) -> String {
        let environment = item.deployment?.environment.name ?? String(localized: "Deployment")
        return switch item.state {
        case .success: String(localized: "\(environment) ready")
        case .failure: String(localized: "\(environment) failed")
        case .running: String(localized: "\(environment) building")
        case .pending: String(localized: "\(environment) queued")
        case .cancelled: String(localized: "\(environment) cancelled")
        case .neutral: environment
        }
    }
}
