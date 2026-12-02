import AppKit

@MainActor
enum StorageStyle {
    static var cardSurface: NSColor { Deck.adaptive(light: Theme.inset, dark: Theme.toolbar) }
    static var cardBorder: NSColor { Theme.separator }

    static func card(cornerRadius: CGFloat = 10) -> FillView {
        let view = FillView(color: cardSurface)
        view.borderColor = cardBorder
        view.cornerRadius = cornerRadius
        return view
    }

    static func iconBadge(
        _ symbol: String, tint: NSColor, boxSize: CGFloat = 30, symbolSize: CGFloat = 14, cornerRadius: CGFloat = 7
    ) -> NSView {
        let box = FillView(color: tint.withAlphaComponent(0.14))
        box.cornerRadius = cornerRadius
        box.translatesAutoresizingMaskIntoConstraints = false
        box.setAccessibilityElement(false)
        let icon = Deck.icon(symbol, size: symbolSize, weight: .semibold, color: tint)
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.setAccessibilityElement(false)
        box.addSubview(icon)
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: boxSize),
            box.heightAnchor.constraint(equalToConstant: boxSize),
            icon.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: box.centerYAnchor),
        ])
        return box
    }

    static func actionButton(
        _ title: String, symbol: String? = nil, style: PartsButton.Background = .quiet,
        accessibility: String? = nil, onClick: @escaping () -> Void
    ) -> PartsButton {
        let button = PartsButton([], background: style, accessibility: accessibility ?? title, onClick: onClick)
        button.fixedHeight = 26
        button.horizontalPadding = 10
        button.spacing = 5
        button.cornerRadius = 6
        setButtonContent(button, title: title, symbol: symbol, accessibility: accessibility ?? title)
        return button
    }

    static func setButtonContent(
        _ button: PartsButton, title: String, symbol: String? = nil, accessibility: String? = nil
    ) {
        let textColor: NSColor = button.background == .accent ? .white : Theme.text
        let iconColor: NSColor = button.background == .accent ? .white : Theme.secondaryText
        var parts = [PartsButton.Part]()
        if let symbol { parts.append(.symbol(symbol, color: iconColor, size: 11.5)) }
        parts.append(.text(title, font: TextLines.system(12, weight: .medium), color: textColor))
        button.parts = parts
        button.setAccessibilityLabel(accessibility ?? title)
    }
}
