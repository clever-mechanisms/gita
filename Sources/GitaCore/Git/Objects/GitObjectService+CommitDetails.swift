import Foundation
import GitaSupport

extension GitObjectService {
    func commitDetails(ref: String) async throws -> CommitDetails {
        try GitInput.validateReference(ref)
        let local = try await queries.localObjectOptions()
        let resolved = try await queries.executor.execute(
            local + ["rev-parse", "--verify", "--end-of-options", ref + "^{commit}"], timeout: 15, outputLimit: 4_096)
        let sha = GitOutput.withoutTerminalLF(resolved.text)
        guard GitParsers.isObjectID(sha) else { throw GitError.invalidReference }
        let format = GitArguments.commitFormat + "%x00%cn%x00%ce%x00%ct%x00%B"
        let output = try await queries.executor.execute(
            local + [
                "-c", "i18n.logOutputEncoding=UTF-8", "show", "--no-patch", "--no-show-signature", "--decorate=short",
                "-z", "--format=" + format, sha, "--",
            ])
        let fields = output.text.split(separator: "\0", omittingEmptySubsequences: false)
        guard fields.count == 12, let commit = GitParsers.commits(output.stdout).first, Double(fields[9]) != nil
        else { throw GitError.invalidReference }
        return CommitDetails(commit: commit, message: String(fields[10]), committer: String(fields[7]))
    }
}
