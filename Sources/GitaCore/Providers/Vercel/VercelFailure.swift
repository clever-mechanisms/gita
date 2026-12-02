import Foundation

extension ProviderCommandFailure {
    static let notLinked = Self(
        status: .notLinked, diagnostic: String(localized: "No linked Vercel checkout is available for this repository.")
    )
}
