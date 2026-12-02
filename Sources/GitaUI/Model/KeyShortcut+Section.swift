extension ShortcutCommand {
    /// The View menu page a section opens.
    static func page(_ section: Section) -> Self? {
        switch section {
        case .history: .allCommits
        case .changes: .localChanges
        case .worktrees: .worktrees
        case .pullRequests: .pullRequests
        case .deployments: .deployments
        case .workflows: .workflows
        default: nil
        }
    }
}
