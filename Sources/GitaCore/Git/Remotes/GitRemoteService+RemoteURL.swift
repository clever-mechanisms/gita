import Foundation
import GitaSupport

/// Remote URLs for display and for the web-page links, from configuration only.
extension GitRemoteService {
    func remoteURL(named name: String) async -> String? {
        guard !name.isEmpty, !name.hasPrefix("-"), name.utf8.count <= 256, !GitInput.containsControlCharacters(name),
            let value = try? await queries.configValue("remote." + name + ".url")
        else { return nil }
        return Self.singleLineDisplayURL(value)
    }

    func defaultRemoteURL() async -> String? {
        guard
            let result = try? await queries.executor.execute(
                ["ls-remote", "--get-url"], timeout: 10, outputLimit: 64 * 1_024, allowFailure: true),
            result.exitCode == 0
        else { return nil }
        return Self.singleLineDisplayURL(GitOutput.withoutTerminalLF(result.text))
    }

    func remoteURLs() async -> [String: String] {
        guard
            let result = try? await queries.executor.execute(
                ["remote", "-v"], timeout: 10, outputLimit: 64 * 1_024, allowFailure: true),
            result.exitCode == 0
        else { return [:] }
        return Self.remoteURLs(fromRemoteList: result.text)
    }

    /// `<name>\t<url> (fetch)` lines as name → display URL (the first fetch URL of a name wins).
    static func remoteURLs(fromRemoteList text: String) -> [String: String] {
        var urls: [String: String] = [:]
        for line in text.split(separator: "\n") {
            guard line.hasSuffix(" (fetch)"), let tab = line.firstIndex(of: "\t") else { continue }
            let name = String(line[..<tab])
            guard !name.isEmpty, urls[name] == nil else { continue }
            let rest = line[line.index(after: tab)...].dropLast(" (fetch)".count)
            guard let url = singleLineDisplayURL(String(rest)) else { continue }
            urls[name] = url
        }
        return urls
    }

    private static func singleLineDisplayURL(_ value: String) -> String? {
        value.isEmpty || value.contains("\n") ? nil : RemoteURLPolicy.displayURL(value)
    }
}
