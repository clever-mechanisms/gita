import AppKit
import GitaCore

/// What a tool row shows for its check state.
struct SetupToolRow: Equatable {
    /// The row's button: what it is called and does.
    enum Action: Equatable {
        case installCommandLineTools, brewInstall, download, setIdentity, signIn, retry
    }
    enum Tone: Equatable { case none, running, idle, attention, success, failure }

    var status: String
    var tone: Tone
    var statusTooltip: String?
    var action: Action?
    var actionTitle: String = ""
    var actionSymbol: String = ""
    var actionTooltip: String?

    /// `installing` wins over the last check; `hasHomebrew` picks between installing and the download page.
    static func make(_ tool: SetupTool, state: SetupToolState?, installing: Bool, hasHomebrew: Bool) -> Self {
        if installing { return Self(status: String(localized: "Installing…"), tone: .running) }
        switch state {
        case nil: return Self(status: String(localized: "Checking…"), tone: .none)
        case .missing?: return missing(tool, hasHomebrew: hasHomebrew)
        case .needsIdentity(let version)?:
            return Self(
                status: String(localized: "Name and email not set"), tone: .attention, statusTooltip: version,
                action: .setIdentity, actionTitle: String(localized: "Set Identity…"),
                actionSymbol: "person.crop.circle")
        case .signedOut(let version)?:
            let command = ([tool.executable] + tool.signInArguments).joined(separator: " ")
            return Self(
                status: String(localized: "Sign in required"), tone: .attention, statusTooltip: version,
                action: .signIn, actionTitle: String(localized: "Sign In…"), actionSymbol: "person.crop.circle",
                actionTooltip: String(localized: "Runs \(command) in Terminal."))
        case .ready(let detail)?: return Self(status: detail, tone: .success)
        case .failed(let message)?:
            return Self(
                status: String(localized: "Unavailable"), tone: .failure, statusTooltip: message, action: .retry,
                actionTitle: String(localized: "Retry"), actionSymbol: "arrow.clockwise")
        }
    }
    private static func missing(_ tool: SetupTool, hasHomebrew: Bool) -> Self {
        let status = String(localized: "Not installed")
        if tool == .git {
            return Self(
                status: status, tone: .idle, action: .installCommandLineTools,
                actionTitle: String(localized: "Install…"),
                actionSymbol: "arrow.down.circle",
                actionTooltip: String(localized: "Installs Apple's Command Line Tools, which include Git."))
        }
        if hasHomebrew {
            return Self(
                status: status, tone: .idle, action: .brewInstall, actionTitle: String(localized: "Install"),
                actionSymbol: "arrow.down.circle", actionTooltip: "brew install " + tool.formula)
        }
        return Self(
            status: status, tone: .idle, action: .download, actionTitle: String(localized: "Download"),
            actionSymbol: "arrow.up.right.square", actionTooltip: tool.downloadURL.absoluteString)
    }
}

@MainActor
extension SetupToolRow.Tone {
    var color: NSColor? {
        switch self {
        case .none: nil
        case .running: Theme.running
        case .idle: Theme.idle
        case .attention: Theme.needsInput
        case .success: Theme.success
        case .failure: Theme.failure
        }
    }
}

@MainActor
extension AgentConnectionState.Tone {
    var color: NSColor {
        switch self {
        case .idle: Theme.idle
        case .attention: Theme.needsInput
        case .success: Theme.success
        }
    }
}
