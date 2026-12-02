import Foundation
import GitaCore

extension ReferenceReviewAction {
    var localizedTitle: String {
        switch self {
        case .renameBranch: String(localized: "Rename branch")
        case .deleteBranch: String(localized: "Delete local branch")
        case .setUpstream(_, let upstream):
            if upstream == nil { String(localized: "Unset upstream") } else { String(localized: "Set upstream") }
        case .createTag: String(localized: "Create tag")
        case .deleteTag: String(localized: "Delete local tag")
        }
    }

    @MainActor func apply(with service: GitService) async throws {
        switch self {
        case .renameBranch(let expected, let name): try await service.renameBranch(expected, to: name)
        case .deleteBranch(let expected): try await service.deleteMergedBranch(expected)
        case .setUpstream(let expected, let upstream): try await service.setUpstream(expected, to: upstream)
        case .createTag(let name, let commitID, let annotation, let pushToAllRemotes):
            try await service.createTag(
                name: name, commitID: commitID, annotation: annotation, pushToAllRemotes: pushToAllRemotes)
        case .deleteTag(let expected, let deleteFromAllRemotes):
            try await service.deleteTag(expected, deleteFromAllRemotes: deleteFromAllRemotes)
        }
    }
}

extension AppModel {
    func applyReference(_ action: ReferenceReviewAction, using expectedService: GitService) async throws {
        try await applyReviewed(action.localizedTitle, using: expectedService, reopen: .referenceAction) {
            try await action.apply(with: $0)
        }
    }
}
