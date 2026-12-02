import AppKit

/// What differs between the installed app, a development build and a test host: the settings domain, the launch
/// arguments, the app's identity and whether process-wide services start. Built once at launch and handed to the
/// shell, so both the release and the development paths run (and are tested) as plain code.
@MainActor
struct AppEnvironment {
    /// A development build: its own settings domain, no single-instance hand-off, no saved window frame, no first
    /// run guide and no login item offer.
    var isDevelopment: Bool
    var defaults: UserDefaults
    var arguments: [String]
    var bundleIdentifier: String
    var bundleURL: URL
    var urlScheme: String
    /// Notifications, agent scanning, the login-shell lookup and other process-wide services. Off in test hosts.
    var startsServices: Bool
    /// The bar the menu bar item lives in (a private bar in test hosts).
    var statusBar: NSStatusBar
    /// Quitting, alerts, the pasteboard and other effects outside the shell's own windows.
    var system = AppSystemHooks()

    static let current = Self(
        isDevelopment: AppIdentity.compiledForDevelopment, defaults: Preference.store, arguments: CommandLine.arguments,
        bundle: .main, startsServices: true, statusBar: .system)

    init(
        isDevelopment: Bool, defaults: UserDefaults, arguments: [String], bundle: Bundle, startsServices: Bool,
        statusBar: NSStatusBar
    ) {
        self.isDevelopment = isDevelopment
        self.defaults = defaults
        self.arguments = arguments
        bundleIdentifier = bundle.bundleIdentifier ?? AppIdentity.defaultBundleIdentifier
        bundleURL = bundle.bundleURL
        urlScheme = Self.urlScheme(in: bundle) ?? AppIdentity.defaultURLScheme
        self.startsServices = startsServices
        self.statusBar = statusBar
    }

    /// `--repository PATH` on the command line.
    var commandLineRepository: URL? {
        guard let index = arguments.firstIndex(of: "--repository"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return URL(fileURLWithPath: arguments[index + 1])
    }

    private static func urlScheme(in bundle: Bundle) -> String? {
        let types = bundle.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]]
        return (types?.first?["CFBundleURLSchemes"] as? [String])?.first
    }
}

extension LoginItem {
    static func shouldOffer(environment: AppEnvironment) -> Bool {
        shouldOffer(
            arguments: environment.arguments, isDevelopment: environment.isDevelopment, defaults: environment.defaults)
    }
}

extension AppUpdater {
    @discardableResult
    func start(environment: AppEnvironment) -> Task<Void, Never>? {
        start(
            isDevelopment: environment.isDevelopment, startsServices: environment.startsServices,
            bundleURL: environment.bundleURL)
    }
}
