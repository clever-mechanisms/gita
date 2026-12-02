import Foundation
import GitaCore

/// The app-level actions the repository window's menus and buttons start (tabs, prompts, Git writes).
/// Each tab's `RepositoryCommandResponder` performs them (the shell sets it); tests record them.
@MainActor
protocol RepositoryCommands: ReferenceMenuCommands, ToolbarMenuCommands {
    func openRepositoryWindow(for section: Section)
    func showActivityDetails()
    func showPerformanceSettings()
    func pushOrSheet()
    func openAuthorTab(_ author: CommitAuthor, in root: URL)
    func removeFromRepositoryList(_ paths: [String])
    func openStackedBranches(baseBranch: String?)
    func openLineHistory(range: LineRangeSpec)
    func inspectStorage(at root: URL)
    func invalidateStorage(repositoryRoot root: URL)
    func cachedStorageSize(for root: URL) -> String?
    func openWorkspaceStorage()
    func storageContext(for root: URL) -> StorageWindowContext
    var storageStore: StorageStore? { get }
    var agentControlFacade: AgentControlFacade? { get }
}

extension RepositoryCommands {
    func openRepositoryWindow(for _: Section) {}
    func showActivityDetails() {}
    func showPerformanceSettings() {}
    func pushOrSheet() { push() }
    func openStackedBranches(baseBranch _: String?) {}
    func openLineHistory(range _: LineRangeSpec) {}
    func inspectStorage(at _: URL) {}
    func invalidateStorage(repositoryRoot _: URL) {}
    func cachedStorageSize(for _: URL) -> String? { nil }
    func openWorkspaceStorage() {}
    func storageContext(for root: URL) -> StorageWindowContext { StorageWindowContext(repositoryRoot: root) }
    var storageStore: StorageStore? { nil }
    var agentControlFacade: AgentControlFacade? { nil }
}
