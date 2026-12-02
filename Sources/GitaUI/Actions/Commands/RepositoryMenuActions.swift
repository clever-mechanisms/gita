import AppKit

@MainActor
@objc protocol RepositoryMenuActions: AnyObject {
    func abortOperation()
    func cherryPickCommit()
    func continueOperation()
    func copyCommit()
    func createTag()
    func deleteBranch(_ sender: NSMenuItem)
    func deleteTag(_ sender: NSMenuItem)
    func editCommits()
    func fetch()
    func fetchNow()
    func manageRemotes()
    func newBranch()
    func newWorktree()
    func pull()
    func pullNow()
    func push()
    func pushOrSheet()
    func renameBranch(_ sender: NSMenuItem)
    func resetCommit()
    func revertCommit()
    func setBranchUpstream(_ sender: NSMenuItem)
    func skipOperation()
    func stash()
}
