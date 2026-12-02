import Foundation

enum AppIdentity {
    static let defaultBundleIdentifier = "dev.clevermechanisms.Gita"
    /// Development runs keep their own settings domain so they never change the installed app's settings.
    static let developmentSuite = "dev.clevermechanisms.Gita.development"
    static let defaultURLScheme = "gita"

    /// The one compile-time switch: everything else reads `isDevelopment`.
    static var compiledForDevelopment: Bool {
        #if DEBUG
            true
        #else
            false
        #endif
    }

    static func settings(development: Bool) -> UserDefaults {
        development ? UserDefaults(suiteName: developmentSuite) ?? .standard : .standard
    }
}
