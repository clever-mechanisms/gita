import AppKit

typealias AlertCompletion = @MainActor (NSApplication.ModalResponse) -> Void

@MainActor
protocol AlertPresenting {
    func present(_ alert: NSAlert, on window: NSWindow?, completion: @escaping AlertCompletion)
}

@MainActor
protocol ActivationPolicyCoordinating {
    func windowWillShow()
    func windowWillClose(_ window: NSWindow)
}

@MainActor
enum AppRuntime {
    static var repositoryWindow: () -> NSWindow? = { nil }
    static var activation: any ActivationPolicyCoordinating = ActivationPolicyCoordinator.shared
}
