import Foundation

extension GitHistoryService {
    func historyIdentity(for key: HistoryKey) -> UUID? { history.identity(for: key) }

    /// Do not walk a large DAG again unless its tips, shallow boundaries, or the requested page changed.
    func cachedHistory(key: HistoryKey, commonDirectory: URL) async throws -> [GitCommit] {
        try Task.checkCancellation()
        if let entry = history.entry, entry.key == key { return entry.commits }
        if let load = history.load, load.key == key {
            let commits = try await load.task.value.commits
            try Task.checkCancellation()
            return commits
        }
        let id = UUID()
        let task = Task { try await validatedHistory(key: key, commonDirectory: commonDirectory) }
        history.load = HistoryCacheState.Load(key: key, id: id, task: task)
        do {
            let (commits, valid) = try await task.value
            // An older request must never overwrite a newer snapshot's cache.
            if history.load?.id == id {
                if valid {
                    history.entry = HistoryCacheState.Entry(key: key, commits: commits)
                    // The references moved: a running walk describes the history before.
                    if historyStream?.snapshot != key { closeHistoryStream() }
                }
                history.load = nil
            }
            try Task.checkCancellation()
            return commits
        } catch {
            if history.load?.id == id { history.load = nil }
            throw error
        }
    }

    /// The page, and whether nothing it depends on moved while it was read (an agent can move refs during log).
    private func validatedHistory(
        key: HistoryKey, commonDirectory: URL
    ) async throws -> (
        commits: [GitCommit], valid: Bool
    ) {
        let commits = try await history(
            limit: key.limit, skip: 0, scope: key.scope,
            known: WalkTips.Known(references: key.references, head: key.head))
        async let refs = queries.executor.execute(GitArguments.referenceList)
        async let head = queries.headCommit()
        let (validatedRefs, validatedHead) = try await (refs, head)
        let valid =
            validatedRefs.stdout == key.references && validatedHead == key.head
            && AncestryMetadata.identity(commonDirectory: commonDirectory) == key.ancestryMetadata
        return (commits, valid)
    }
}
