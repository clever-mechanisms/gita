import Foundation

/// Constructs and runs Git requests with the checkout’s execution policy.
extension GitExecutor {
    /// Runs `git` in the repository root. Every command gets a pager-free, colour-free, unquoted-path invocation
    /// and literal pathspecs; reads also skip optional locks and a repository-supplied fsmonitor hook.
    /// A non-zero exit throws Git's (redacted) diagnostic unless `allowFailure`.
    func execute(
        _ arguments: [String], timeout: GitTimeout = .standard,
        outputLimit: Int = CommandRequest.defaultOutputLimit, allowFailure: Bool = false, mutation: Bool = false,
        editors: GitEditorEnvironment? = nil
    ) async throws -> CommandResult {
        var request = try await gitRequest(arguments, outputLimit: outputLimit, mutation: mutation)
        request.editors = editors
        timeout.apply(to: &request)
        let result = try await runner.run(request)
        guard allowFailure || result.exitCode == 0 else { throw Self.failure(result) }
        return result
    }

    /// The request `execute` runs: Git in the repository root with the global options and, for a read, the
    /// fsmonitor hardening.
    func gitRequest(_ arguments: [String], outputLimit: Int, mutation: Bool = false) async throws -> CommandRequest {
        try Task.checkCancellation()
        let directory = try await repositoryRoot()
        let hardening = mutation ? [] : await FSMonitorHardening.shared.readOptions(root: directory, runner: runner)
        try Task.checkCancellation()
        let command = GitArguments.globalOptions(for: arguments, mutation: mutation) + hardening + arguments
        return CommandRequest.git(command, directory: directory, outputLimit: outputLimit)
    }

    /// Git's own diagnostic, with credentials embedded in any URL removed; remote errors can echo such a URL.
    static func failure(_ result: CommandResult) -> GitError {
        let message = String(decoding: result.stderr, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        let safe = redactingCredentials(message)
        return .commandFailed(
            safe.isEmpty ? String(localized: "Git exited with status \(result.exitCode).") : String(safe.prefix(4_096)))
    }

    /// Drops the user-information part of every `scheme://user[:password]@` URL. The password may itself contain
    /// `@` or `/`, so everything up to the last `@` of the whitespace-free token goes.
    static func redactingCredentials(_ text: String) -> String {
        text.replacingOccurrences(of: #"([A-Za-z][A-Za-z0-9+.-]*://)\S*@"#, with: "$1", options: .regularExpression)
    }
}

/// Exit statuses with a meaning beyond success and failure.
enum GitExit {
    /// Usage error, e.g. an option this Git version does not know.
    static let usage: Int32 = 129
}
