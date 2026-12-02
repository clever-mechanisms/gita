import Foundation

public struct ProviderListing<Context: Sendable, Signals: Sendable>: Sendable {
    public var provider: ProviderKind
    public var items: [ProviderItem]
    public var status: ProviderStatus
    public var diagnostic: String?
    public var checkedAt: Date
    /// Validated hosted repository/project identity, independent of the local worktree.
    public var sourceID: String?
    var context: Context?
    var signals: Signals?

    public init(
        provider: ProviderKind, items: [ProviderItem], status: ProviderStatus, diagnostic: String? = nil,
        checkedAt: Date = Date(), sourceID: String? = nil
    ) {
        self.provider = provider
        self.items = items
        self.status = status
        self.diagnostic = diagnostic
        self.checkedAt = checkedAt
        self.sourceID = sourceID
    }
}

typealias ProviderItemReport = ProviderListing<Never, Never>
