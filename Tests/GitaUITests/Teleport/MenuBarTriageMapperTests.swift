import Foundation
import GitaCore
import Testing

@testable import GitaUI

@MainActor
struct MenuBarTriageMapperTests {
    @Test func mapsActionableCardsToTheirWorkspaceAndGitHubAccount() throws {
        let root = URL(filePath: "/tmp/triage")
        let settings = AppTestDefaults()
        let account = GitHubAccountID(try #require(GitHubLogin("reviewer")))
        GitHubAccountStore(defaults: settings.defaults).choose(account, sourceID: "github:org/repo")
        var state = MenuPanelState()
        state.names[ProviderActivity.key(root)] = "Client"
        state.workspaces = ["first", "second"].map {
            .init(id: $0, title: $0, presence: .window, repositories: [MenuPanelState.Repository.id(root)])
        }
        func card(_ id: String, _ kind: PanelAttention.Item.Kind, _ path: String? = nil) -> PanelAttention.Item {
            .init(
                id: id, kind: kind, repository: root, detail: "Details",
                url: path.flatMap { URL(string: "https://github.com/org/repo/" + $0) })
        }
        state.attention = [
            card("agent", .agentWaiting(tool: .codex, session: "session")),
            card("review", .reviewRequested, "pull/12"), card("checks", .checksFailed, "actions/runs/34"),
            card("conflict", .conflicts), card("missing", .reviewRequested), card("wrong", .checksFailed, "pull/12"),
        ]
        let items = MenuBarTriageMapper.items(from: state, defaults: settings.defaults)
        #expect(items.map(\.id) == ["triage:agent", "triage:review", "triage:checks"])
        #expect(items.allSatisfy { $0.contextBadge == "Client" && $0.subtitle == "Details" })
        #expect(items.map(\.signalState) == [.pending, .pending, .failure])
        #expect(
            items.map(\.kind) == [
                .jumpToAgentTerminal(
                    .init(
                        workspaceID: "first", repoPath: root, sessionID: "session",
                        agentName: AgentTool.codex.displayName)),
                .approvePullRequest(number: 12, owner: "org", repo: "repo", repoPath: root, account: .named(account)),
                .rerunFailedCIJobs(runID: 34, owner: "org", repo: "repo", repoPath: root, account: .named(account)),
            ])
        #expect(items.compactMap(MenuBarTriageMapper.attentionID) == ["agent", "review", "checks"])
        let untagged = TriageItem(
            id: "other", title: "Title", subtitle: "", contextBadge: "", signalState: .neutral,
            kind: items[0].kind)
        #expect(MenuBarTriageMapper.attentionID(for: untagged) == nil)
    }

    @Test func avoidsDuplicatingRepositoryNameFromPanelAttentionDetails() throws {
        let root = URL(filePath: "/tmp/demo", directoryHint: .isDirectory)
        let worktree = URL(filePath: "/tmp/demo-wt", directoryHint: .isDirectory)
        let prURL = try #require(URL(string: "https://github.com/org/demo/pull/12"))
        let runURL = try #require(URL(string: "https://github.com/org/demo/actions/runs/34"))
        let sessions = [
            MenuBarFixtures.Session(id: "plain", state: .needsInput, repository: root, title: nil).make(),
            MenuBarFixtures.Session(id: "titled", state: .needsInput, repository: root, title: "Fix layout").make(),
            MenuBarFixtures.Session(id: "wt", state: .needsInput, repository: root, checkout: worktree).make(),
        ]
        var repo = MenuPanelState.Repository(root: root, name: "demo", branch: "main")
        repo.pullRequests = [.init(number: 12, title: "Fix login", reviewRequested: true, url: prURL)]
        repo.checks = .init(state: .failure, run: .init(name: "CI", url: runURL))
        let attention = PanelAttention.items(.init(repositories: [repo], sessions: sessions))
        let state = MenuPanelState(repositories: [repo], attention: attention, sessions: sessions)
        let items = Dictionary(
            uniqueKeysWithValues: MenuBarTriageMapper.items(from: state).map { ($0.id, $0) })

        let plain = try #require(items["triage:agent:plain"])
        #expect(plain.contextBadge == "demo" && plain.subtitle.isEmpty)
        #expect(MenuBarTriageRowView.subtitleText(for: plain) == "demo")

        let titled = try #require(items["triage:agent:titled"])
        #expect(titled.contextBadge == "demo" && titled.subtitle == "Fix layout")
        #expect(MenuBarTriageRowView.subtitleText(for: titled) == "demo · Fix layout")

        let wtItem = try #require(items["triage:agent:wt"])
        #expect(wtItem.contextBadge == "demo" && wtItem.subtitle == "demo-wt")
        #expect(MenuBarTriageRowView.subtitleText(for: wtItem) == "demo · demo-wt")

        let review = try #require(items["triage:review:\(repo.id)#12"])
        #expect(review.contextBadge == "demo" && review.subtitle == "#12 Fix login")
        #expect(MenuBarTriageRowView.subtitleText(for: review) == "demo · #12 Fix login")

        let checks = try #require(items["triage:checks:\(repo.id)"])
        #expect(checks.contextBadge == "demo" && checks.subtitle == "main · CI")
        #expect(MenuBarTriageRowView.subtitleText(for: checks) == "demo · main · CI")
    }
}
