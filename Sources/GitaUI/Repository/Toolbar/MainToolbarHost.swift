import AppKit

/// What the main window's toolbar needs from the app shell: the active model, validation, the selected tab's
/// commands and the panes it toggles.
@MainActor
protocol MainToolbarHost: NSToolbarItemValidation {
    var model: AppModel { get }
    var toolbarResponder: NSResponder & ToolbarMenuCommands { get }
    func toggleRepositorySidebar()
    func toggleAgentsPane()
    func showAgentsPane()
    /// File ▸ Workspace: switch, New, Rename and Delete.
    func workspaceSwitcherMenu() -> NSMenu?
    func pillDropOperation(for pasteboard: NSPasteboard) -> NSDragOperation
    func performPillDrop(from pasteboard: NSPasteboard, anchor: NSView) -> Bool
}
