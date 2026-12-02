import AppKit
import GitaCore

extension ControlPlaneFacade {
    @discardableResult public func showWorkspaceCommandCenter(
        workspaceTitle: String, repositories: [WorkspaceRepository],
        providerReports: [URL: [ProviderReport]], onOpenRepository: @escaping @MainActor (URL) -> Void
    ) -> NSWindowController {
        showWorkspaceCommandCenter(
            workspaceTitle: workspaceTitle, repositories: repositories, providerReports: providerReports,
            tabColor: { TabColor(rawValue: $0).map(Theme.tabColor) }, onOpenRepository: onOpenRepository)
    }

    static func repositories(
        for workspace: Workspace, session: RepositoryTabSession? = nil,
        defaults: UserDefaults = Preference.store
    ) -> [WorkspaceRepository] {
        let tabs =
            session ?? RepositoryTabSession.restore(from: defaults, key: workspace.sessionKey) ?? RepositoryTabSession()
        let groups = tabs.tabGroups
        return tabs.repositories.enumerated().map { index, root in
            let group = groups.first { $0.members.contains(root) }?.group
            return WorkspaceRepository(
                root: root, colorIndex: index,
                tabColorRawValue: (tabs.color(for: root) ?? group?.color)?.rawValue, groupName: group?.name)
        }
    }
}
