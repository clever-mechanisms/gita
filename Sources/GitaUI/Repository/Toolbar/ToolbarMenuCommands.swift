import Foundation

@MainActor
protocol ToolbarMenuCommands: AnyObject {
    func openRepositoryTab(_ url: URL)
    func newWorktree()
}
