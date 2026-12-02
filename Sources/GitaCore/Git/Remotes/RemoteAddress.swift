import Foundation

struct RemoteAddress: Equatable {
    enum Transport: Equatable { case web, ssh }

    let transport: Transport
    let host: String
    let user: String?
    let path: String

    private static let webSchemes: Set<String> = ["https", "http", "git"]
    private static let sshSchemes: Set<String> = ["ssh", "git+ssh", "ssh+git"]

    init?(_ remote: String) {
        guard !remote.isEmpty, !remote.contains(where: { $0.isWhitespace || $0.isNewline }) else { return nil }
        if remote.contains("://") {
            guard let url = URLComponents(string: remote), let scheme = url.scheme?.lowercased(),
                let host = url.host, !host.isEmpty, url.query == nil, url.fragment == nil
            else { return nil }
            if Self.webSchemes.contains(scheme) {
                transport = .web
            } else if Self.sshSchemes.contains(scheme) {
                transport = .ssh
            } else {
                return nil
            }
            self.host = host.lowercased()
            // A URL carrying a password (a token) gives no hint: nothing from it is used but host and path.
            user = url.password == nil ? url.user : nil
            path = Self.trimmed(url.path)
            return
        }
        // scp-like `[user@]host:path`; a local path has no colon before its first slash.
        guard !remote.hasPrefix("/"), !remote.hasPrefix("."), !remote.hasPrefix("~"),
            let colon = remote.firstIndex(of: ":")
        else { return nil }
        let authority = remote[..<colon]
        guard !authority.contains("/") else { return nil }
        let parts = authority.split(separator: "@", maxSplits: 1, omittingEmptySubsequences: false)
        guard let host = parts.last, !host.isEmpty else { return nil }
        transport = .ssh
        self.host = host.lowercased()
        user = parts.count == 2 ? String(parts[0]) : nil
        path = Self.trimmed(String(remote[remote.index(after: colon)...]))
    }

    private static func trimmed(_ path: String) -> String {
        let value = String(path.drop(while: { $0 == "/" }))
        return value.hasSuffix(".git") ? String(value.dropLast(4)) : value
    }
}
