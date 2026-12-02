import Darwin
import Foundation

/// This copy's facts, read from the running bundle.
package enum AppInfo {
    private static var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }
    package static var version: String { info["CFBundleShortVersionString"] as? String ?? "dev" }
    package static var build: String { info["CFBundleVersion"] as? String ?? "dev" }
    package static var revision: String? { (info["GitaSourceRevision"] as? String).map { String($0.prefix(7)) } }
    package static var system: String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(os.majorVersion).\(os.minorVersion)" + (os.patchVersion > 0 ? ".\(os.patchVersion)" : "")
    }
    package static var architecture: String {
        #if arch(arm64)
            "Apple silicon"
        #else
            "Intel"
        #endif
    }
    /// The folder this copy runs from, for local display in About. A quarantined download that was copied rather than
    /// moved runs from a temporary copy macOS makes (App Translocation).
    package static var location: String { location(of: Bundle.main.bundleURL, home: realHome) }
    /// Privacy-safe install location category for public GitHub bug reports (never leaks volume or folder names).
    package static var bugReportLocation: String { bugReportLocation(of: Bundle.main.bundleURL, home: realHome) }
    /// One line for Copy Version Info: app, version, build, macOS, architecture, location.
    package static var summary: String { formattedSummary(location: location) }
    /// One line for a public GitHub bug report: app, version, build, macOS, architecture, location category.
    package static var bugReportSummary: String { formattedSummary(location: bugReportLocation) }

    private static func formattedSummary(location: String) -> String {
        "Gitā \(version) (\(build)\(revision.map { ", \($0)" } ?? "")) · \(system) · \(architecture) · \(location)"
    }

    package static func location(of bundle: URL, home: String) -> String {
        let path = bundle.standardizedFileURL.path
        if path.contains("/AppTranslocation/") { return String(localized: "Temporary copy (App Translocation)") }
        let folder = bundle.standardizedFileURL.deletingLastPathComponent().path
        if !home.isEmpty, folder == home || folder.hasPrefix(home + "/") { return "~" + folder.dropFirst(home.count) }
        return folder
    }

    /// Categorizes install locations for public GitHub bug reports without leaking raw volume or folder names.
    package static func bugReportLocation(of bundle: URL, home: String) -> String {
        let path = bundle.standardizedFileURL.path
        if path.contains("/AppTranslocation/") { return "App Translocation" }
        let folder = bundle.standardizedFileURL.deletingLastPathComponent().path
        if folder == "/Applications" || folder.hasPrefix("/Applications/") { return "/Applications" }
        if !home.isEmpty, folder == home || folder.hasPrefix(home + "/") { return "~" }
        if folder == "/Volumes" || folder.hasPrefix("/Volumes/") { return "external volume" }
        return "other"
    }

    package static func thirdPartyNoticesURL(in bundle: Bundle = .main) -> URL? {
        guard
            let url = bundle.url(
                forResource: "ThirdParty-Notices", withExtension: "txt", subdirectory: "ThirdParty"),
            FileManager.default.fileExists(atPath: url.path)
        else { return nil }
        return url
    }

    /// The user's real home folder; `NSHomeDirectory()` may return a sandbox container.
    private static var realHome: String {
        guard let entry = getpwuid(getuid()), let dir = entry.pointee.pw_dir else { return "" }
        return String(cString: dir)
    }
}
