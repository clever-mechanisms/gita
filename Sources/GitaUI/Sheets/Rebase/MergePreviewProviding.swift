import AppKit
import GitaCore

@MainActor
protocol MergePreviewProviding: AnyObject {
    var badge: NSView { get }
    var onOpen: (() -> Void)? { get set }
    func update(onto: String, steps: [GitRebaseStep])
    func cancel()
    func present(on window: NSWindow, onto: String, steps: [GitRebaseStep])
}
