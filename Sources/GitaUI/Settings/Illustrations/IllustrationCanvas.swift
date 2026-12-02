import AppKit

@MainActor
enum IllustrationCanvas {
    private static let radius: CGFloat = 12
    static let laneGap: CGFloat = 18
    static let nodeRadius: CGFloat = 4.5

    static let transition: TimeInterval = 0.4

    /// Ease in and out: slow at both ends.
    static func eased(_ value: CGFloat) -> CGFloat {
        let clamped = min(max(value, 0), 1)
        return clamped * clamped * (3 - 2 * clamped)
    }

    /// The scene's card: a soft gradient from the inset surface to the window's, with a hairline border.
    static func panel(_ bounds: NSRect) {
        let shape = NSBezierPath(
            roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        NSGradient(starting: Theme.inset, ending: Theme.window)?.draw(in: shape, angle: -90)
        Theme.separator.setStroke()
        shape.lineWidth = 1
        shape.stroke()
    }

    // MARK: Pieces

    static func lane(_ index: Int) -> NSColor { Style.graphColors[index % Style.graphColors.count] }

    static func laneX(_ lane: Int, in rect: NSRect) -> CGFloat { rect.minX + 10 + CGFloat(lane) * laneGap }

    /// Draws `text` with its top-left at `point`; returns its width.
    @discardableResult
    static func text(
        _ text: String, at point: NSPoint, font: NSFont, color: NSColor, alpha: CGFloat = 1, width: CGFloat? = nil
    ) -> CGFloat {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let string = NSAttributedString(
            string: text,
            attributes: [.font: font, .foregroundColor: color.withAlphaComponent(alpha), .paragraphStyle: style])
        let size = string.size()
        string.draw(in: NSRect(x: point.x, y: point.y, width: width ?? ceil(size.width) + 1, height: ceil(size.height)))
        return min(size.width, width ?? size.width)
    }

    static func node(_ center: NSPoint, color: NSColor, alpha: CGFloat = 1, hollow: Bool = false) {
        let dot = NSBezierPath(
            ovalIn: NSRect(
                x: center.x - nodeRadius, y: center.y - nodeRadius, width: nodeRadius * 2, height: nodeRadius * 2))
        Theme.window.withAlphaComponent(alpha).setFill()
        dot.fill()
        color.withAlphaComponent(alpha).set()
        dot.lineWidth = 2
        if hollow { dot.stroke() } else { dot.fill() }
    }

    /// A lane line from `start` to `end`: straight on one lane, a smooth bend between two.
    static func edge(from start: NSPoint, to end: NSPoint, color: NSColor, alpha: CGFloat = 1) {
        let path = NSBezierPath()
        path.lineWidth = 2
        path.lineCapStyle = .round
        path.move(to: start)
        if abs(start.x - end.x) < 0.5 {
            path.line(to: end)
        } else {
            let middle = (start.y + end.y) / 2
            path.curve(
                to: end, controlPoint1: NSPoint(x: start.x, y: middle), controlPoint2: NSPoint(x: end.x, y: middle))
        }
        color.withAlphaComponent(alpha).setStroke()
        path.stroke()
    }

    /// A rounded label: an optional image, then the text, tinted with `color`; returns its width.
    @discardableResult
    static func pill(
        _ title: String, at point: NSPoint, color: NSColor, image: NSImage? = nil, alpha: CGFloat = 1
    ) -> CGFloat {
        let font = Theme.captionEmphasis
        let imageWidth: CGFloat = image == nil ? 0 : 14
        let rect = NSRect(x: point.x, y: point.y, width: pillWidth(title, image: image != nil), height: 18)
        let shape = NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5)
        color.withAlphaComponent(0.16 * alpha).setFill()
        shape.fill()
        color.withAlphaComponent(0.45 * alpha).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        image?.draw(
            in: NSRect(x: rect.minX + 6, y: rect.minY + 3, width: 11, height: 11), from: .zero, operation: .sourceOver,
            fraction: alpha, respectFlipped: true, hints: nil)
        text(
            title, at: NSPoint(x: rect.minX + 7 + imageWidth, y: rect.minY + 2), font: font, color: color, alpha: alpha)
        return rect.width
    }

    /// How wide `pill` draws `title`.
    static func pillWidth(_ title: String, image: Bool) -> CGFloat {
        textWidth(title, font: Theme.captionEmphasis) + (image ? 14 : 0) + 14
    }

    /// How wide `text` draws in `font`, rounded up.
    static func textWidth(_ text: String, font: NSFont) -> CGFloat {
        ceil(NSAttributedString(string: text, attributes: [.font: font]).size().width)
    }

    /// The On/Off tag at the top right of a scene that plays a setting.
    static func stateTag(_ isOn: Bool, in rect: NSRect) {
        let tag = isOn ? String(localized: "On") : String(localized: "Off")
        pill(
            tag, at: NSPoint(x: rect.maxX - pillWidth(tag, image: false), y: rect.minY),
            color: isOn ? Theme.accentText : Theme.secondaryText)
    }
}
