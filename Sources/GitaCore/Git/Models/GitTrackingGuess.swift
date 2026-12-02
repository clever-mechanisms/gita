import Foundation

/// What the last status said about a working-tree file, used only to start the likely diff early.
public enum GitTrackingGuess: Sendable {
    case tracked, untracked, unknown
}
