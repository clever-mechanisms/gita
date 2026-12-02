import Foundation

extension GitService {
    /// Every local and remote-tracking branch's tip commit date, by full name; empty when the read fails.
    public func branchDates() async -> [String: Date] {
        await reference.branchDates()
    }

    /// Read only the selected reference and the state relevant to its review.
    public func referenceDetails(fullName: String) async throws -> GitReferenceDetails {
        try await reference.referenceDetails(fullName: fullName)
    }

    /// Up to `limit` branch names most recently checked out in this working tree; empty when reflog is missing.
    public func recentBranches(limit: Int = 5) async -> [String] {
        await reference.recentBranches(limit: limit)
    }

    public func renameBranch(_ expected: GitReferenceDetails, to name: String) async throws {
        try await reference.renameBranch(expected, to: name)
    }

    public func deleteMergedBranch(_ expected: GitReferenceDetails) async throws {
        try await reference.deleteMergedBranch(expected)
    }

    public func setUpstream(_ expected: GitReferenceDetails, to upstream: GitReferenceDetails?) async throws {
        try await reference.setUpstream(expected, to: upstream)
    }

    /// An unsigned tag at an exact commit; configured signing programs never run.
    public func createTag(
        name: String, commitID: String, annotation: String?, pushToAllRemotes: Bool = false
    ) async throws {
        try await reference.createTag(
            name: name, commitID: commitID, annotation: annotation, pushToAllRemotes: pushToAllRemotes)
    }

    /// Pushes an existing local tag to `remote`, or to every configured remote when `remote` is nil.
    public func pushTag(name: String, to remote: String? = nil) async throws {
        try await reference.pushTag(name: name, to: remote)
    }

    /// Deletes a tag on `remote` without touching any local tag.
    public func deleteRemoteTag(name: String, on remote: String) async throws {
        try await reference.deleteRemoteTag(name: name, on: remote)
    }

    public func deleteTag(_ expected: GitReferenceDetails, deleteFromAllRemotes: Bool = false) async throws {
        try await reference.deleteTag(expected, deleteFromAllRemotes: deleteFromAllRemotes)
    }
}
