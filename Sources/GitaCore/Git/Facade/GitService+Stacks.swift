import Foundation

extension GitService {
    public func detectBranchStacks(
        baseBranch: String? = nil, includeSingleLayerBranches: Bool = false
    ) async throws
        -> [BranchStack]
    {
        try await stacks.detectBranchStacks(
            baseBranch: baseBranch, includeSingleLayerBranches: includeSingleLayerBranches)
    }

    public func previewStackRestack(
        stack: BranchStack, onto ontoRef: String? = nil
    ) async throws
        -> BranchStackRestackPreview
    {
        try await stacks.previewStackRestack(stack: stack, onto: ontoRef)
    }

    /// Binds the mutation to the destination, commits and complete set of local refs shown in the review sheet.
    public func restackBranchStack(
        _ reviewed: BranchStackRestackPreview
    ) async throws -> BranchStackRestackResult {
        try await stacks.restackBranchStack(reviewed)
    }
}
