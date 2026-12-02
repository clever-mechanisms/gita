import Foundation

package enum AppIdentity {
    package static let defaultBundleIdentifier = "dev.clevermechanisms.Gita"
    /// Development runs keep their own settings domain so they never change the installed app's settings.
    package static let developmentSuite = "dev.clevermechanisms.Gita.development"
    package static let defaultURLScheme = "gita"

    /// The one compile-time switch: everything else reads `isDevelopment`.
    package static var compiledForDevelopment: Bool {
        #if DEBUG
            true
        #else
            false
        #endif
    }

    package static func commandLineRepository(in arguments: [String]) -> URL? {
        guard let index = arguments.firstIndex(of: "--repository"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return URL(fileURLWithPath: arguments[index + 1])
    }

    package static func settings(development: Bool) -> UserDefaults {
        development ? UserDefaults(suiteName: developmentSuite) ?? .standard : .standard
    }
}
