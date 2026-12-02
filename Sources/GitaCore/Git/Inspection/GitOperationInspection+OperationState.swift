import Foundation
import GitaSupport

extension GitOperationInspection {
    func operationState() async throws -> GitOperationState? { try await operationContext().state }

    func operationContext() async throws -> (state: GitOperationState?, head: String?) {
        async let directory = queries.executor.execute(["rev-parse", "--absolute-git-dir"])
        async let head = queries.headCommit()
        let (directoryResult, headID) = try await (directory, head)
        let gitDirectory = URL(fileURLWithPath: GitOutput.withoutTerminalLF(directoryResult.text))
        return (try OperationStateReader.read(directory: gitDirectory, head: headID), headID)
    }

    func requireNoOperation() async throws {
        guard try await operationState() == nil else { throw GitError.operationActive }
        guard try await unmergedIndex().isEmpty else { throw GitError.unresolvedConflicts }
    }

    func requireCleanOperationStart() async throws {
        try await requireNoOperation()
        guard try await hasCleanTrackedFiles() else { throw GitError.dirtyTrackedFiles }
    }

    func hasCleanTrackedFiles(options: [String] = []) async throws -> Bool {
        GitParsers.status(try await queries.executor.execute(options + GitArguments.trackedStatus).stdout).changes
            .isEmpty
    }

    func unmergedIndex(path: String? = nil) async throws -> Data {
        let local = try await queries.localObjectOptions()
        return try await queries.executor.execute(
            local + ["ls-files", "--unmerged", "--stage", "-z", "--"] + (path.map { [$0] } ?? [])
        )
        .stdout
    }
}
