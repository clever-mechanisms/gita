import Foundation
import GitaCore

@MainActor
protocol ReferenceMenuCommands: AnyObject {
    func openRepositoryTab(_ url: URL)
    func newBranchFrom(_ startPoint: String, suggestion: String)
    func checkoutReference(_ fullName: String)
    func advanceLocalBranch(_ fullName: String)
    func newWorktreeFor(branch: String)
    func pull()
    func push()
    func forcePush()
    func pushBranch(_ name: String)
    func mergeReference(_ fullName: String)
    func rebaseOntoReference(_ fullName: String)
    func createTagAt(_ commit: GitCommit)
    func cherryPick(_ commit: GitCommit)
    func pushTag(_ name: String, to remote: String?)
    func deleteRemoteTag(_ name: String, on remote: String)
}
