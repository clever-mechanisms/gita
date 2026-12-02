import Foundation
import GitaSupport

/// Commit, switch and create branches.
extension GitWorkingTreeService {
    func commit(message: String, amending expectedHead: String? = nil) async throws {
        try Self.requireCommitMessage(message)
        if let expectedHead { try Self.requireCommitIdentity(expectedHead) }
        try await queries.executor.mutate { git in
            try await self.inspection.requireNoOperation()
            try await self.requireExpectedHead(expectedHead)
            _ = try await git.execute(
                Self.commitArguments(message, amending: expectedHead != nil), timeout: .untilIdle, mutation: true)
        }
    }

    private static func requireCommitMessage(_ message: String) throws {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GitError.emptyMessage }
        guard !message.contains("\0") else { throw CommandError.invalidArgument }
    }

    private static func requireCommitIdentity(_ id: String) throws {
        guard GitParsers.isObjectID(id) else { throw GitError.invalidReference }
    }

    private static func commitArguments(_ message: String, amending: Bool) -> [String] {
        (amending ? ["commit", "--amend", "--allow-empty"] : ["commit"]) + ["-m", message]
    }

    private func requireExpectedHead(_ expected: String?) async throws {
        guard let expected else { return }
        guard try await queries.headCommit() == expected else { throw GitError.staleReference }
    }

    func checkout(ref: String) async throws {
        try GitInput.validateReference(ref)
        try await queries.executor.mutate { _ in
            try await self.inspection.requireNoOperation()
            try await self.checkoutResolved(ref)
        }
    }

    func advanceLocalBranch(to remoteRef: String) async throws {
        try GitInput.validateReference(remoteRef)
        guard remoteRef.hasPrefix(GitReference.Kind.remote.prefix) else { throw GitError.invalidReference }
        try await queries.executor.mutate { _ in
            try await self.inspection.requireNoOperation()
            guard let name = try await self.localName(ofRemoteBranch: remoteRef),
                try await self.queries.localBranchExists(name)
            else { throw GitError.invalidReference }
            try await self.fastForward(name, to: remoteRef)
        }
    }

    private func checkoutResolved(_ ref: String) async throws {
        let local = ref.dropPrefix(GitReference.Kind.branch.prefix) ?? ref
        if try await queries.localBranchExists(local) {
            _ = try await queries.executor.execute(["switch", "--", local], mutation: true)
        } else if ref.hasPrefix(GitReference.Kind.remote.prefix) {
            try await switchToRemoteBranch(ref)
        } else {
            let sha = try await queries.resolveCommit(ref)
            _ = try await queries.executor.execute(["switch", "--detach", "--", sha], mutation: true)
        }
    }

    private func switchToRemoteBranch(_ ref: String) async throws {
        if let name = try await localName(ofRemoteBranch: ref), try await queries.localBranchExists(name) {
            try await checkoutExistingLocal(name, remote: ref)
            return
        }
        let remoteBranch = String(ref.dropFirst(GitReference.Kind.remote.prefix.count))
        _ = try await queries.executor.execute(["switch", "--track", "--", remoteBranch], mutation: true)
    }

    /// Lands on `ref` through the local branch when that is the same commit or a fast-forward onto it. A branch
    /// that tracks `ref` is switched to even when it has commits of its own. Otherwise HEAD detaches at `ref`.
    private func checkoutExistingLocal(_ name: String, remote ref: String) async throws {
        let local = try await queries.resolveCommit(GitReference.Kind.branch.prefix + name)
        let target = try await queries.resolveCommit(ref)
        let advances = try await mayAdvance(name, local: local, target: target, remote: ref)
        if local == target || advances {
            try await fastForward(name, to: ref)
            return
        }
        if try await upstreamName(of: name) == ref {
            _ = try await queries.executor.execute(["switch", "--", name], mutation: true)
            return
        }
        _ = try await queries.executor.execute(["switch", "--detach", "--", target], mutation: true)
    }

    /// A branch with no upstream, or with `ref` as its upstream, can move forward onto `target`.
    private func mayAdvance(_ name: String, local: String, target: String, remote ref: String) async throws -> Bool {
        let upstream = try await upstreamName(of: name)
        guard upstream == nil || upstream == ref else { return false }
        return try await queries.isAncestor(local, of: target)
    }

    /// Switches to `name` and moves it to `ref` when `name` is that commit or an ancestor of it.
    private func fastForward(_ name: String, to ref: String) async throws {
        let local = try await queries.resolveCommit(GitReference.Kind.branch.prefix + name)
        let target = try await queries.resolveCommit(ref)
        let ancestor = try await queries.isAncestor(local, of: target)
        guard local == target || ancestor else { throw GitError.notFastForward }
        _ = try await queries.executor.execute(["switch", "--", name], mutation: true)
        if local != target { _ = try await queries.executor.execute(["merge", "--ff-only", target], mutation: true) }
    }

    /// `refs/remotes/<remote>/<branch>` → `<branch>`, for the longest configured remote name (names may contain
    /// slashes); nil when no remote owns the ref.
    private func localName(ofRemoteBranch ref: String) async throws -> String? {
        let remotes = try await queries.remoteNames().sorted { $0.utf8.count > $1.utf8.count }
        for remote in remotes {
            if let name = ref.dropPrefix(GitReference.Kind.remote.prefix + remote + "/"), !name.isEmpty { return name }
        }
        return nil
    }

    /// The full name of `branch`'s upstream, or nil without one. `rev-parse` prints `--end-of-options` on its own
    /// line before the ref, so the ref is the last line.
    private func upstreamName(of branch: String) async throws -> String? {
        let result = try await queries.executor.execute(
            ["rev-parse", "--symbolic-full-name", "--end-of-options", branch + "@{upstream}"], allowFailure: true)
        guard result.exitCode == 0 else { return nil }
        let name = GitOutput.lines(result.text).last ?? ""
        return name.hasPrefix("refs/") ? name : nil
    }

    func createBranch(name: String, from startPoint: String? = nil) async throws {
        try await queries.executor.mutate { git in
            try await self.inspection.requireNoOperation()
            try await self.queries.validateBranch(name)
            var arguments = ["switch", "-c", name]
            if let startPoint { arguments.append(try await self.queries.resolveCommit(startPoint, verify: true)) }
            _ = try await git.execute(arguments, mutation: true)
        }
    }
}
