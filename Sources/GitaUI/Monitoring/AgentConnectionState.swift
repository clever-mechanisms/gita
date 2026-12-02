import Foundation
import GitaCore

/// An agent row: whether Gita's hooks and skill are in place, and what Install would do.
struct AgentConnectionState: Equatable {
    enum Tone: Equatable { case idle, attention, success }

    var status: String
    var tone: Tone
    var actionTitle: String
    var showsAction: Bool
    /// Why the hooks or the skill cannot be installed, one reason per line; nil when there is none.
    var unavailableReasons: String?

    /// `toolMissing`: the agent itself is not installed (its configuration folder does not exist). `throughOrca`: Orca
    /// reports the agents' states, so nothing of Gitā's is offered unless some of it is already there.
    static func make(
        hooks: AgentMonitor.HookStatus, skill: AgentHookInstallState, toolMissing: Bool, throughOrca: Bool = false
    ) -> Self {
        let hooksDone = hooks == .installed
        let skillDone = skill == .installed
        let needsUpdate = hooks == .needsUpdate || skill == .needsUpdate
        if throughOrca && !toolMissing && !hooksDone && !skillDone && !needsUpdate {
            return Self(
                status: throughOrcaStatus, tone: .success, actionTitle: String(localized: "Install"),
                showsAction: false, unavailableReasons: nil)
        }
        let open = hooks == .notInstalled || skill == .notInstalled || needsUpdate
        let (status, tone) = summary(
            hooksDone: hooksDone, skillDone: skillDone, needsUpdate: needsUpdate, toolMissing: toolMissing)
        var reasons: [String] = []
        if case .unavailable(let reason) = hooks, !toolMissing { reasons.append(reason) }
        if case .unavailable(let reason) = skill, !toolMissing { reasons.append(reason) }
        return Self(
            status: status, tone: tone,
            actionTitle: needsUpdate ? String(localized: "Update") : String(localized: "Install"), showsAction: open,
            unavailableReasons: reasons.isEmpty ? nil : reasons.joined(separator: "\n"))
    }
    private static func summary(
        hooksDone: Bool, skillDone: Bool, needsUpdate: Bool, toolMissing: Bool
    ) -> (String, Tone) {
        if toolMissing { return (String(localized: "Not installed"), .idle) }
        if hooksDone && skillDone { return (String(localized: "Hooks and skill"), .success) }
        if needsUpdate { return (String(localized: "Update available"), .attention) }
        if hooksDone { return (String(localized: "Hooks"), .success) }
        if skillDone { return (String(localized: "Skill"), .success) }
        return (String(localized: "Not connected"), .idle)
    }
    static var throughOrcaStatus: String { String(localized: "Through Orca") }
    static var throughOrcaTooltip: String {
        String(localized: "Orca reports this agent’s state, so Gitā needs no hooks of its own.")
    }
    /// Where the agent keeps its configuration, as the Install tooltip names it.
    static func home(_ tool: AgentTool) -> String { tool == .codex ? "~/.codex" : "~/.claude" }
}
