import Foundation

extension GitService {
    public func createStash(_ request: StashCreateRequest) async throws {
        try await stashes.createStash(request)
    }

    public func popStash(
        ref: String, expectedCommitID: String? = nil, restoreIndex: Bool = true
    ) async throws -> StashPopOutcome {
        try await stashes.popStash(ref: ref, expectedCommitID: expectedCommitID, restoreIndex: restoreIndex)
    }

    public func dropStash(ref: String, expectedCommitID: String? = nil) async throws {
        try await stashes.dropStash(ref: ref, expectedCommitID: expectedCommitID)
    }

    public func createBranchFromStash(
        name: String, ref: String, expectedCommitID: String? = nil
    ) async throws {
        try await stashes.createBranchFromStash(name: name, ref: ref, expectedCommitID: expectedCommitID)
    }
}
