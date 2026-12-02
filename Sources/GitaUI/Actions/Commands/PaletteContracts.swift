import Foundation

struct PaletteCommandDescriptor {
    let id: String
    let title: String
    let symbol: String

    @MainActor init(_ source: some CommandPaletteSource) {
        id = source.paletteID
        title = Self.commandTitle(source.title)
        symbol = source.paletteSymbol
    }

    static func commandTitle(_ menuTitle: String) -> String {
        menuTitle.hasSuffix("…") ? String(menuTitle.dropLast()) : menuTitle
    }
}

@MainActor
protocol CommandPaletteSource {
    var paletteID: String { get }
    var title: String { get }
    var paletteSymbol: String { get }
}
