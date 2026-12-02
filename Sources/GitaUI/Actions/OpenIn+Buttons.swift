import AppKit

extension OpenIn {
    static func folderButtons(_ folder: URL) -> [NSView] {
        var actions: [NSView] = []
        if let terminal = Self.terminalChoice() {
            let name = terminal.name
            let button = PartsButton.app(String(localized: "Open in \(name)"), icon: terminal.icon) {
                Self.terminal(folder)
            }
            button.toolTip = String(localized: "Opens a new \(name) window in this folder.")
            actions.append(button)
        }
        if let editor = Self.editorApp {
            let name = Self.name(editor)
            let button = PartsButton.app(
                String(localized: "Open in \(name)"), icon: NSWorkspace.shared.icon(forFile: editor.path)
            ) { Self.editor(folder) }
            button.toolTip = String(localized: "Opens this folder in \(name).")
            actions.append(button)
        }
        return actions
    }
}

extension AgentsPaneView {
    convenience init(frame: NSRect = .zero, choices: AgentsPaneChoices = .shared) {
        self.init(frame: frame, choices: choices, folderActions: OpenIn.folderButtons)
    }
}
