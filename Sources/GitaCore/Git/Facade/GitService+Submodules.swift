import Foundation

extension GitService {
    /// Lists submodules with status, recorded SHA, URL, and configured branch.
    public func submodules() async throws -> [GitSubmodule] {
        try await submodules.submodules()
    }

    /// Initializes and checks out submodules (`git submodule update --init`). Explicit user mutation only.
    public func initializeSubmodules(path: String? = nil, recursive: Bool = false) async throws {
        try await submodules.initializeSubmodules(path: path, recursive: recursive)
    }

    /// Updates initialized submodules (`git submodule update`). Explicit user mutation only.
    public func updateSubmodules(path: String? = nil, recursive: Bool = false) async throws {
        try await submodules.updateSubmodules(path: path, recursive: recursive)
    }

    /// Synchronizes submodule remote URLs from `.gitmodules` (`git submodule sync`). Explicit user mutation only.
    public func syncSubmodules(path: String? = nil, recursive: Bool = false) async throws {
        try await submodules.syncSubmodules(path: path, recursive: recursive)
    }
}
