import Foundation
import GitaSupport

/// What an Amend Last Commit would rewrite: HEAD's message, and whether that commit is already public.
extension GitWorkingTreeService {
    func amendCommit() async throws -> GitAmendCommit? {
        guard let id = try await queries.headCommit() else { return nil }
        async let details = object.commitDetails(ref: id)
        async let published = publishedUpstream()
        async let detached = headIsDetached()
        let loaded = try await details
        let baseTree = try await amendBaseTree(for: loaded.commit)
        let upstream = try await published
        return try await GitAmendCommit(
            id: id, message: loaded.message, baseTree: baseTree, isPublished: upstream != nil,
            isDetached: detached, upstream: upstream)
    }

    func stagedChanges(against base: String) async throws -> [FileChange] {
        try GitInput.validateReference(base)
        let data = try await queries.executor.execute(
            ["diff", "--cached"] + GitArguments.safeDiff + ["--name-status", "-z", "--find-renames", base, "--"]
        ).stdout
        return GitParsers.changedFiles(data)
    }

    func restoreStagedToHead(paths: [String]) async throws {
        try GitInput.validatePaths(paths)
        guard !paths.isEmpty else { return }
        try await queries.executor.mutate { git in
            guard try await self.queries.headCommit() != nil else { return }
            async let headPaths = git.execute(["ls-tree", "--name-only", "-z", "HEAD", "--"] + paths)
            async let indexPaths = git.execute(["ls-files", "-z", "--"] + paths)
            let valid = Set(
                try await GitOutput.nulFields(headPaths.stdout) + GitOutput.nulFields(indexPaths.stdout)
            ).filter { !$0.isEmpty }.sorted()
            guard !valid.isEmpty else { return }
            _ = try await git.execute(["restore", "--staged", "--"] + valid, mutation: true)
        }
    }

    private func amendBaseTree(for commit: GitCommit) async throws -> String {
        if let parent = commit.parents.first {
            let check = try await queries.executor.execute(
                ["rev-parse", "--verify", "--quiet", parent + "^{tree}"], allowFailure: true)
            if check.exitCode == 0 { return parent }
            guard check.exitCode == 1 else { throw GitExecutor.failure(check) }
        }
        let empty = try await queries.executor.execute(["hash-object", "-t", "tree", "/dev/null"], outputLimit: 256)
        return GitOutput.withoutTerminalLF(empty.text)
    }

    /// The upstream short name (e.g. `origin/main`) when `@{upstream}` exists and already contains HEAD.
    private func publishedUpstream() async throws -> String? {
        let upstream = try await queries.executor.execute(
            ["rev-parse", "--abbrev-ref", "--symbolic-full-name", "--quiet", "@{upstream}"], allowFailure: true)
        guard upstream.exitCode == 0 else {
            guard upstream.exitCode == 1 || upstream.exitCode == 128 else { throw GitExecutor.failure(upstream) }
            return nil
        }
        guard try await queries.isAncestor("HEAD", of: "@{upstream}") else { return nil }
        let name = GitOutput.withoutTerminalLF(upstream.text).trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    private func headIsDetached() async throws -> Bool {
        let result = try await queries.executor.execute(["symbolic-ref", "--quiet", "HEAD"], allowFailure: true)
        if result.exitCode == 1 { return true }
        guard result.exitCode == 0 else { throw GitExecutor.failure(result) }
        return false
    }
}
