import Foundation
import GitaCore

/// Projects actionable `MenuPanelState` attention cards into zero-switch `TriageItem`s.
@MainActor
enum MenuBarTriageMapper {
    static let idPrefix = "triage:"

    static func attentionID(for item: TriageItem) -> String? {
        guard item.id.hasPrefix(Self.idPrefix) else { return nil }
        return String(item.id.dropFirst(Self.idPrefix.count))
    }

    static func items(from state: MenuPanelState, defaults: UserDefaults = Preference.store) -> [TriageItem] {
        let accounts = GitHubAccountStore(defaults: defaults)
        let workspaceByRepo = workspaceLookup(state.workspaces)
        return state.attention.compactMap { item -> TriageItem? in
            let repoName = repositoryName(for: item.repository, in: state)
            switch item.kind {
            case .agentWaiting(let tool, let sessionID):
                let home = state.sessions.first { $0.id == sessionID }.map(PanelRowBuilder.home) ?? item.repository
                let agentRepoName = repositoryName(for: home, in: state)
                let jump = AgentTerminalJumpTarget(
                    workspaceID: workspaceByRepo[MenuPanelState.Repository.id(item.repository)] ?? "",
                    repoPath: item.repository,
                    sessionID: sessionID,
                    agentName: tool.displayName)
                return TriageItem(
                    id: Self.idPrefix + item.id,
                    title: String(localized: "\(tool.displayName) is waiting"),
                    subtitle: subtitle(item.detail, repoName: agentRepoName),
                    contextBadge: agentRepoName,
                    signalState: .pending,
                    kind: .jumpToAgentTerminal(jump))
            case .reviewRequested:
                guard let url = item.url, let parsed = TeleportParser.parse(url.absoluteString),
                    case .pullRequest(let owner, let repo, let number, _) = parsed.query
                else { return nil }
                let account = accounts.use(for: "github:\(owner.lowercased())/\(repo.lowercased())")
                return TriageItem(
                    id: Self.idPrefix + item.id,
                    title: String(localized: "Review PR #\(number)"),
                    subtitle: subtitle(item.detail, repoName: repoName),
                    contextBadge: repoName,
                    signalState: .pending,
                    kind: .approvePullRequest(
                        number: number, owner: owner, repo: repo, repoPath: item.repository, account: account))
            case .checksFailed:
                guard let url = item.url, let parsed = TeleportParser.parse(url.absoluteString),
                    case .workflowRun(let owner, let repo, let runID, _, _) = parsed.query
                else { return nil }
                let account = accounts.use(for: "github:\(owner.lowercased())/\(repo.lowercased())")
                return TriageItem(
                    id: Self.idPrefix + item.id,
                    title: String(localized: "CI failed"),
                    subtitle: subtitle(item.detail, repoName: repoName),
                    contextBadge: repoName,
                    signalState: .failure,
                    kind: .rerunFailedCIJobs(
                        runID: runID, owner: owner, repo: repo, repoPath: item.repository, account: account))
            case .conflicts:
                return nil
            }
        }
    }

    private static func repositoryName(for url: URL, in state: MenuPanelState) -> String {
        state.names[ProviderActivity.key(url)] ?? url.lastPathComponent
    }

    private static func subtitle(_ detail: String, repoName: String) -> String {
        if detail == repoName { return "" }
        let prefix = repoName + " · "
        if detail.hasPrefix(prefix) { return String(detail.dropFirst(prefix.count)) }
        return detail
    }

    private static func workspaceLookup(_ workspaces: [MenuPanelState.Workspace]) -> [String: String] {
        var lookup: [String: String] = [:]
        for workspace in workspaces {
            for repoID in workspace.repositories where lookup[repoID] == nil {
                lookup[repoID] = workspace.id
            }
        }
        return lookup
    }
}
