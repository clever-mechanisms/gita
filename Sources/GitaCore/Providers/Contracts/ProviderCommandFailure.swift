import Foundation

/// A failed provider read: a status token and a fixed, bounded diagnostic. Raw CLI output never reaches it.
struct ProviderCommandFailure: Error, Sendable, Hashable {
    var status: ProviderStatus
    var diagnostic: String
    /// Set when the account could not access a hosted resource, so another account may succeed.
    var access: ProviderAccessProblem?

    static let cancelled = Self(
        status: .cancelled, diagnostic: String(localized: "Provider request was cancelled."))

    static let invalidIdentity = Self(
        status: .unavailable,
        diagnostic: String(localized: "The provider item has an invalid identity. Refresh its list and try again."))

    static func notInstalled(_ tool: ProviderTool) -> Self {
        Self(
            status: .notInstalled,
            diagnostic: String(localized: "Install the \(tool.displayName) CLI to connect this provider."))
    }

    static func timedOut(_ tool: ProviderTool) -> Self {
        Self(
            status: .timedOut, diagnostic: String(localized: "\(tool.displayName) did not respond within 20 seconds."))
    }

    static func tooLarge(_ tool: ProviderTool) -> Self {
        Self(
            status: .responseTooLarge, diagnostic: String(localized: "\(tool.displayName) exceeded the response limit.")
        )
    }

    static func incomplete(_ tool: ProviderTool) -> Self {
        Self(
            status: .unavailable, diagnostic: String(localized: "\(tool.displayName) could not complete the request."))
    }

    static func unsupportedResponse(_ tool: ProviderTool) -> Self {
        Self(
            status: .unavailable, diagnostic: String(localized: "\(tool.displayName) returned an unsupported response.")
        )
    }

    static func unverified(_ tool: ProviderTool) -> Self {
        Self(
            status: .unavailable,
            diagnostic: String(localized: "\(tool.displayName) returned details that could not be verified."))
    }
}

/// Why a repository is hidden from the account that asked: another signed-in account may see it.
enum ProviderAccessProblem: Sendable, Hashable {
    /// The resource is hidden from the requesting account.
    case notVisible
    /// The organization requires this account to authorize single sign-on first.
    case ssoRequired
}
