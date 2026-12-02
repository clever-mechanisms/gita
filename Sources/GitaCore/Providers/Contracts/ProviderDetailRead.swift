import Foundation

/// One bounded detail read for a provider item.
public struct ProviderDetailRead<Content: Sendable>: Sendable {
    public var target: ProviderTarget
    public var content: Content?
    public var status: ProviderStatus
    public var diagnostic: String?

    public init(
        target: ProviderTarget, content: Content? = nil, status: ProviderStatus, diagnostic: String? = nil
    ) {
        self.target = target
        self.content = content
        self.status = status
        self.diagnostic = diagnostic
    }

    init(target: ProviderTarget, failure: ProviderCommandFailure) {
        self.init(target: target, status: failure.status, diagnostic: failure.diagnostic)
    }

    func map<T>(_ transform: (Content) -> T) -> ProviderDetailRead<T> {
        ProviderDetailRead<T>(target: target, content: content.map(transform), status: status, diagnostic: diagnostic)
    }
}
