import Foundation

public typealias ProviderReport = ProviderListing<VercelContext, VercelSignals>
public typealias GitHubListing = GitHubList<ProviderReport>

extension ProviderReport {
    public var vercel: VercelContext? {
        get { context }
        set { context = newValue }
    }

    public var vercelSignals: VercelSignals? {
        get { signals }
        set { signals = newValue }
    }

    init(_ listing: ProviderItemReport) {
        self.init(
            provider: listing.provider, items: listing.items, status: listing.status, diagnostic: listing.diagnostic,
            checkedAt: listing.checkedAt, sourceID: listing.sourceID)
    }
}
