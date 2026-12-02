import Foundation

/// A file that names a rebase session by id: the pending pointer before Git starts, the marker while it runs.
protocol RebaseSessionPointer {
    var id: String { get }
}

struct RebaseMarker: Codable, Sendable, RebaseSessionPointer {
    let version: Int
    let id: String
    let manifestDigest: String
    let rebaseIdentity: String
}

struct RebasePending: Codable, RebaseSessionPointer {
    let version: Int
    let id: String
    let manifestDigest: String
}

enum RebaseSessionLayout {
    static let container = "gita-rebase"
    static let markerName = "gita-session"
    static let pendingName = "gita-rebase-pending"
    static func validID(_ id: String) -> Bool { UUID(uuidString: id)?.uuidString == id }
}
