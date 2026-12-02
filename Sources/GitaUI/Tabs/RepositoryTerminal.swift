import AppKit
import GitaCore

extension TerminalPanelView {
    convenience init() {
        self.init { directory, launch in
            TerminalView(session: TerminalSession(directory: directory, launch: launch))
        }
    }
}

extension TerminalSession {
    convenience init(
        directory: URL, launch: Launch = .shell, spawn: @escaping Spawn = spawnPseudoTerminal,
        hop: @escaping Hop = mainQueue,
        makeCommand: @escaping (Launch, URL) -> PseudoTerminal.Command = { command($0, in: $1) }
    ) {
        self.init(
            directory: directory, launch: launch, discardScript: { ReviewScripts.discard($0) },
            spawn: spawn, hop: hop, makeCommand: makeCommand)
    }
}
