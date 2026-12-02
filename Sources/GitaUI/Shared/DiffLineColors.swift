import AppKit

@MainActor
enum DiffLineColors {
    static let tintAlpha: CGFloat = 0.14
    static let wordTintAlpha: CGFloat = 0.30
    private static let tints: [Character: NSColor] = [
        "+": NSColor.systemGreen.withAlphaComponent(tintAlpha),
        "-": NSColor.systemRed.withAlphaComponent(tintAlpha),
        "@": NSColor.systemBlue.withAlphaComponent(tintAlpha),
    ]
    private static let wordTints: [Character: NSColor] = [
        "+": NSColor.systemGreen.withAlphaComponent(wordTintAlpha),
        "-": NSColor.systemRed.withAlphaComponent(wordTintAlpha),
    ]
    private static let gutterBars: [Character: NSColor] = [
        "+": .systemGreen,
        "-": .systemRed,
    ]

    static func tintColor(for kind: Character) -> NSColor? { tints[kind] }
    static func wordTintColor(for kind: Character) -> NSColor? { wordTints[kind] }
    static func gutterBarColor(for kind: Character) -> NSColor? { gutterBars[kind] }
}
