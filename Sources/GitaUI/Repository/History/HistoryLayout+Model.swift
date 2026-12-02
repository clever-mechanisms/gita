import GitaCore

extension HistoryLayout {
    @MainActor func rows(for mode: HistoryMode, commits: [GitCommit], model: AppModel) -> [GraphRow] {
        switch mode {
        case .search:
            // Search omits ancestors, so connecting rows would imply false ancestry.
            commits.map { _ in GraphRow(lane: 0, color: 0, incoming: [], outgoing: []) }
        case .authorFilter: model.inlineAuthorGraph
        case .focused: model.focusedGraph
        case .all: graph
        }
    }
}
