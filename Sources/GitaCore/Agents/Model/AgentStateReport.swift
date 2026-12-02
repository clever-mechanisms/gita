import Foundation

/// A session state another app reports for an agent in one checkout (Orca, for the agents in its terminals).
public struct AgentStateReport: Sendable, Hashable {
    public var tool: AgentTool
    /// The checkout's root, as Git reports it (symlinks resolved).
    public var checkout: String
    public var state: AgentState

    public init(tool: AgentTool, checkout: String, state: AgentState) {
        self.tool = tool
        self.checkout = checkout
        self.state = state
    }
}
