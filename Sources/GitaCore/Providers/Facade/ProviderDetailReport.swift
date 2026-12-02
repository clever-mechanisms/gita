import Foundation

public enum ProviderDetail: Sendable {
    case pullRequest(PullRequestDetail)
    case workflowRun(WorkflowRunDetail)
    case deployment(DeploymentDetail)
}

public typealias ProviderDetailReport = ProviderDetailRead<ProviderDetail>
