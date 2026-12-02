import Foundation
import GitaCore

extension RemoteManagementAction {
    var localizedTitle: String {
        switch self {
        case .add: String(localized: "Add remote")
        case .setURL: String(localized: "Edit remote URL")
        case .rename: String(localized: "Rename remote")
        case .remove: String(localized: "Remove remote")
        case .fetch: String(localized: "Fetch remote")
        }
    }

    @MainActor func apply(with service: GitService) async throws {
        switch self {
        case .add(let name, let url): try await service.addRemote(name: name, url: url)
        case .setURL(let expected, let url): try await service.setRemoteURL(expected, url: url)
        case .rename(let expected, let name): try await service.renameRemote(expected, to: name)
        case .remove(let expected): try await service.removeRemote(expected)
        case .fetch(let expected): try await service.fetchRemote(expected)
        }
    }
}

extension AppModel {
    func applyRemote(_ action: RemoteManagementAction, using expectedService: GitService) async throws {
        try await applyReviewed(action.localizedTitle, using: expectedService, reopen: .action) {
            try await action.apply(with: $0)
        }
    }
}
