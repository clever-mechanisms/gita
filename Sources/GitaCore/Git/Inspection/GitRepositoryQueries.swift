import Foundation
import GitaSupport
import os

/// Repository reads and shared command presets. The installed Git's object-access capability is
/// cached per checkout, while configuration and object identities are always read afresh.
final class GitRepositoryQueries: Sendable {
    let executor: GitExecutor
    private let noLazyFetch = OSAllocatedUnfairLock(initialState: GitFeatureProbe.unknown)

    init(executor: GitExecutor) { self.executor = executor }

    // MARK: Local object access

    /// Options that keep object reads local: `--no-lazy-fetch` where Git supports it. An older Git cannot promise
    /// that, so a partial clone (which would fetch missing objects) is refused there instead. The repository
    /// configuration is re-read every time: it can change while a review is open.
    func localObjectOptions() async throws -> [String] {
        if try await probeNoLazyFetch() { return ["--no-lazy-fetch"] }
        let partialClone = try await executor.execute(
            ["config", "--null", "--get-all", "extensions.partialclone"], timeout: 10, outputLimit: 256 * 1_024,
            allowFailure: true)
        let promisors = try await executor.execute(
            ["config", "--null", "--type=bool", "--get-regexp", #"^remote\..*\.promisor$"#], timeout: 10,
            outputLimit: 256 * 1_024, allowFailure: true)
        guard [0, 1].contains(partialClone.exitCode), [0, 1].contains(promisors.exitCode) else {
            throw RepositoryInspectionError.objectConfigurationUnverified
        }
        let hasPromisor = promisors.stdout.split(separator: GitOutput.nul).contains {
            $0.suffix(5).elementsEqual(Data("\ntrue".utf8))
        }
        guard partialClone.exitCode == 1, !hasPromisor else {
            throw RepositoryInspectionError.partialCloneUnsupported
        }
        return []
    }

    private func probeNoLazyFetch() async throws -> Bool {
        if case .known(let supported) = noLazyFetch.withLock({ $0 }) { return supported }
        let probe = try await executor.execute(
            ["--no-lazy-fetch", "--version"], timeout: 10, outputLimit: 4_096, allowFailure: true)
        guard probe.exitCode == 0 || probe.exitCode == GitExit.usage else {
            throw RepositoryInspectionError.objectInspectionUnknown
        }
        noLazyFetch.withLock { $0 = .known(probe.exitCode == 0) }
        return probe.exitCode == 0
    }

    /// Reference review reads: local objects only, replacement refs off, a 20 s deadline and a 2 MB cap.
    func referenceCommand(
        _ arguments: [String], allowFailure: Bool = false, mutation: Bool = false
    ) async throws -> CommandResult {
        let local = try await localObjectOptions()
        return try await executor.execute(
            ["--no-replace-objects"] + local + arguments, timeout: 20, outputLimit: 2 * 1_024 * 1_024,
            allowFailure: allowFailure, mutation: mutation)
    }

    /// Reset and remote management: no hooks, no fsmonitor, accepted exit codes only, and a fixed `failure`
    /// message instead of Git's diagnostic, which can contain configuration values and credentials.
    func managementCommand(
        _ arguments: [String], timeout: GitTimeout = 20, outputLimit: Int = CommandRequest.defaultOutputLimit,
        allowed: Set<Int32> = [0], mutation: Bool = false,
        failure: any Error = RepositoryInspectionError.managementStateUnreadable
    ) async throws -> CommandResult {
        let result = try await executor.execute(
            ["-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false"] + arguments,
            timeout: timeout, outputLimit: outputLimit, allowFailure: true, mutation: mutation)
        guard allowed.contains(result.exitCode) else { throw failure }
        return result
    }

    // MARK: Repository locations

    /// The repository's `.git` directories, as Git reports them (absolute, symlinks unresolved).
    func gitDirectories() async throws -> (gitDirectory: String, commonDirectory: String) {
        async let directory = executor.execute(
            ["rev-parse", "--absolute-git-dir"], timeout: 10, outputLimit: 64 * 1_024)
        async let common = executor.execute(
            ["rev-parse", "--path-format=absolute", "--git-common-dir"], timeout: 10, outputLimit: 64 * 1_024)
        let (directoryResult, commonResult) = try await (directory, common)
        return (GitOutput.withoutTerminalLF(directoryResult.text), GitOutput.withoutTerminalLF(commonResult.text))
    }

    /// HEAD's commit, or nil in an unborn repository.
    func headCommit() async throws -> String? {
        let head = try await executor.execute(["rev-parse", "--verify", "--quiet", "HEAD"], allowFailure: true)
        return head.exitCode == 0 ? GitOutput.withoutTerminalLF(head.text) : nil
    }

    func isAncestor(_ ancestor: String, of descendant: String) async throws -> Bool {
        let result = try await executor.execute(
            ["merge-base", "--is-ancestor", ancestor, descendant], allowFailure: true)
        if result.exitCode == 0 { return true }
        if result.exitCode == 1 { return false }
        throw GitExecutor.failure(result)
    }

    func localBranchExists(_ name: String) async throws -> Bool {
        try await executor.execute(["show-ref", "--verify", "--quiet", "refs/heads/" + name], allowFailure: true)
            .exitCode == 0
    }

    func remoteNames() async throws -> [String] { GitOutput.lines(try await executor.execute(["remote"]).text) }

    /// The value of a single-valued configuration key; nil when unset or set more than once.
    func singleConfigValue(_ key: String) async throws -> String? {
        let result = try await executor.execute(["config", "--null", "--get-all", key], allowFailure: true)
        let values = result.stdout.split(separator: GitOutput.nul, omittingEmptySubsequences: false)
        guard result.exitCode == 0, values.count == 2, values[1].isEmpty, !values[0].isEmpty else { return nil }
        return String(data: Data(values[0]), encoding: .utf8)
    }

    /// One configuration value; nil when unset or empty.
    func configValue(_ key: String) async throws -> String? {
        let result = try await executor.execute(["config", "--get", key], outputLimit: 64 * 1_024, allowFailure: true)
        let value = GitOutput.withoutTerminalLF(result.text)
        return result.exitCode == 0 && !value.isEmpty ? value : nil
    }

    func resolveCommit(_ ref: String, verify: Bool = false) async throws -> String {
        try GitInput.validateReference(ref)
        if !verify && GitParsers.isObjectID(ref) { return ref }
        let result = try await executor.execute(["rev-parse", "--verify", "--end-of-options", ref + "^{commit}"])
        let sha = GitOutput.withoutTerminalLF(result.text)
        guard GitParsers.isObjectID(sha) else { throw GitError.invalidReference }
        return sha
    }

    /// A branch name Git itself accepts (`check-ref-format --branch`).
    func validateBranch(_ ref: String) async throws {
        try GitInput.validateReference(ref)
        _ = try await executor.execute(["check-ref-format", "--branch", ref])
    }
}
