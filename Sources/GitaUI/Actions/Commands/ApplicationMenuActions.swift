import AppKit

@MainActor
@objc protocol ApplicationMenuActions: AnyObject {
    func cloneRepository()
    func initializeRepository()
    func openRepository()
    func refresh()
    func showStorageInspector()
}
