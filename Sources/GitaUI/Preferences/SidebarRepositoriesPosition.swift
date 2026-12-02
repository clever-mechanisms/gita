import Foundation

/// Where the collapsible `REPOSITORIES` drawer sits in the sidebar: above or below the open repository's pane.
enum SidebarRepositoriesPosition: String, CaseIterable, Sendable {
    case top
    case bottom

    static let `default`: Self = .bottom

    init(stored raw: String) {
        self = Self(rawValue: raw) ?? .default
    }

    var title: String {
        switch self {
        case .top: String(localized: "Top")
        case .bottom: String(localized: "Bottom")
        }
    }

    var menuTitle: String {
        switch self {
        case .top: String(localized: "Show at Top")
        case .bottom: String(localized: "Show at Bottom")
        }
    }
}
