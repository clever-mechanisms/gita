import Foundation

extension GitService {
    public static func initialize(
        at destination: URL, branch: String = "main", runner: any CommandRunning = CommandRunner()
    ) async throws -> URL {
        try await GitAcquisition.initialize(at: destination, branch: branch, runner: runner)
    }

    public static func initialize(
        existing directory: URL, branch: String = "main", runner: any CommandRunning = CommandRunner()
    ) async throws -> URL {
        try await GitAcquisition.initialize(existing: directory, branch: branch, runner: runner)
    }

    /// Inherited hooks and templates are disabled for this operation; existing CLI authentication is kept.
    public static func clone(
        remote: String, to destination: URL, runner: any CommandRunning = CommandRunner()
    ) async throws -> URL {
        try await GitAcquisition.clone(remote: remote, to: destination, runner: runner)
    }
}
