import Foundation
import GitaCore

extension AgentSession {
    var monitoringRoot: URL { repositoryRoot ?? checkoutRoot ?? workingDirectory }
}
