import Foundation

public struct GitAmendCommit: Sendable, Equatable {
    public var id: String
    public var message: String
    /// The tree to compare the index against while amending: HEAD's first parent, or the empty tree for a root
    /// commit.
    public var baseTree: String
    /// HEAD is contained in the branch's upstream, so publishing the rewrite needs a force push.
    public var isPublished: Bool
    public var isDetached: Bool
    /// Abbreviated upstream name (e.g. `origin/main`) when `isPublished` is true.
    public var upstream: String?

    public init(
        id: String, message: String, baseTree: String = "", isPublished: Bool, isDetached: Bool,
        upstream: String? = nil
    ) {
        self.id = id
        self.message = message
        self.baseTree = baseTree
        self.isPublished = isPublished
        self.isDetached = isDetached
        self.upstream = upstream
    }
}
