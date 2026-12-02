import AppKit

extension Theme {
    /// Repository tab and tab group colours (tab context menu). Tabs fill with them translucent; group chips draw
    /// their name in them.
    static func tabColor(_ color: TabColor) -> NSColor {
        switch color {
        case .red: identityRed
        case .orange: identityOrange
        case .yellow: identityYellow
        case .green: identityGreen
        case .blue: identityBlue
        case .purple: identityPurple
        case .pink: identityPink
        case .grey: identityGrey
        }
    }
}
