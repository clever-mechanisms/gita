import GitaCore

/// Whether Local Changes' Staged list reads the working-tree index against HEAD (`.off`) or against the amended
/// commit's base tree (`.armed`).
enum AmendStaging: Equatable {
    case off
    case armed(base: String, head: String, files: [FileChange])

    var isArmed: Bool {
        if case .armed = self { return true }
        return false
    }

    var base: String? {
        if case .armed(let base, _, _) = self { return base }
        return nil
    }

    var files: [FileChange] {
        if case .armed(_, _, let files) = self { return files }
        return []
    }
}
