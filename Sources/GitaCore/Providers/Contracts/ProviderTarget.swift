import Foundation

public enum ProviderItemKind: String, Sendable, Hashable {
    case pullRequest, workflowRun, check, deployment, agent, other
}

/// Command identity comes from validated provider data, never a display title.
public enum ProviderTarget: Sendable, Hashable, Codable {
    case pullRequest(repository: String, number: Int)
    case workflowRun(repository: String, runID: Int64, attempt: Int)
    case deployment(reference: String, projectName: String, scope: String?)
}
