import Foundation

/// One provider CLI invocation: the program, its arguments and environment, and the GitHub account it runs as.
struct ProviderCommand: Sendable {
    var tool: ProviderTool
    var executable: String
    var arguments: [String]
    var environment: ChildEnvironmentPolicy
    var preflightFailure: ProviderCommandFailure?
    var exitFailure: (@Sendable (Int32) -> ProviderCommandFailure?)?

    init(_ tool: ProviderTool, _ arguments: [String]) {
        self.tool = tool
        executable = tool.executable
        self.arguments = arguments
        environment = tool.environment
    }
}
