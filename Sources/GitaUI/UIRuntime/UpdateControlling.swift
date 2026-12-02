import Foundation

enum UpdateState: Equatable, Sendable {
    case idle
    case checking
    case upToDate
    case available(String)
    case failed(String)
}

@MainActor
protocol UpdateControlling: AnyObject {
    var state: UpdateState { get }
    var availableVersion: String? { get }
    var pendingVersion: String? { get }
    var lastUpdateCheckDate: Date? { get }
    var canRunUpdateAction: Bool { get }
    var isEnabled: Bool { get }
    var automaticallyChecksForUpdates: Bool { get set }
    var automaticallyDownloadsUpdates: Bool { get set }
    func checkForUpdates()
    func installAvailableUpdate()
    func observe(_ handler: @escaping @MainActor () -> Void) -> UUID
    func removeObserver(_ id: UUID)
}
