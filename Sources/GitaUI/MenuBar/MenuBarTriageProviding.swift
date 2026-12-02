import AppKit

@MainActor
protocol MenuBarTriageProviding {
    func rows(
        for state: MenuPanelState, limit: Int, reveal: @escaping (String) -> Void
    )
        -> [(view: NSView, attentionID: String?)]
}
