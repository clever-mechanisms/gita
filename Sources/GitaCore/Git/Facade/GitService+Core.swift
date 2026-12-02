import Foundation

extension GitService {
    func resolveCommit(_ ref: String, verify: Bool = false) async throws -> String {
        try await queries.resolveCommit(ref, verify: verify)
    }

    func validateBranch(_ ref: String) async throws {
        try await queries.validateBranch(ref)
    }

    func localBranchExists(_ name: String) async throws -> Bool {
        try await queries.localBranchExists(name)
    }

    func execute(
        _ arguments: [String], timeout: GitTimeout = .standard,
        outputLimit: Int = CommandRequest.defaultOutputLimit, allowFailure: Bool = false, mutation: Bool = false,
        editors: GitEditorEnvironment? = nil
    ) async throws -> CommandResult {
        try await executor.execute(
            arguments, timeout: timeout, outputLimit: outputLimit, allowFailure: allowFailure, mutation: mutation,
            editors: editors)
    }

    func gitRequest(_ arguments: [String], outputLimit: Int, mutation: Bool = false) async throws -> CommandRequest {
        try await executor.gitRequest(arguments, outputLimit: outputLimit, mutation: mutation)
    }

    static func failure(_ result: CommandResult) -> GitError {
        GitExecutor.failure(result)
    }

    static func redactingCredentials(_ text: String) -> String {
        GitExecutor.redactingCredentials(text)
    }

    func localObjectOptions() async throws -> [String] {
        try await queries.localObjectOptions()
    }

    func headCommit() async throws -> String? {
        try await queries.headCommit()
    }
}
