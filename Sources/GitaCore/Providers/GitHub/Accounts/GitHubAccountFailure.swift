import Foundation

extension ProviderCommandFailure {
    static func github(_ problem: ProviderAccessProblem) -> Self {
        switch problem {
        case .notVisible:
            Self(
                status: .accessDenied,
                diagnostic: String(localized: "The GitHub account in use can’t see this repository."),
                access: problem)
        case .ssoRequired:
            Self(
                status: .accessDenied,
                diagnostic: String(
                    localized: """
                        The organization requires single sign-on for the GitHub account in use. Authorize it on \
                        github.com, then refresh.
                        """),
                access: problem)
        }
    }

    /// A `gita-gh` command whose account is no longer signed in to `gh`.
    static func signedOut(_ account: GitHubAccountID) -> Self {
        if let profile = account.profile {
            let path = profile.displayPath
            return Self(
                status: .signInRequired,
                diagnostic: String(
                    localized: """
                        The GitHub account \(account.login.value) is not signed in (\(path)). Run \
                        GH_CONFIG_DIR=\(path) gh auth login in Terminal, then refresh.
                        """))
        }
        return Self(
            status: .signInRequired,
            diagnostic: String(
                localized: """
                    The GitHub account \(account.login.value) is not signed in. Run gh auth login in Terminal, then \
                    refresh.
                    """))
    }
}
