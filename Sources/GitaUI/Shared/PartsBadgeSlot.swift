import AppKit

/// A square accessory that can reuse the view previously installed in the same slot.
struct PartsBadgeSlot: Equatable {
    let value: AnyHashable
    let side: CGFloat
    let view: @MainActor (NSView?) -> NSView

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.value == rhs.value && lhs.side == rhs.side }
}
