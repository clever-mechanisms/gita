import AppKit
import GitaCore

@MainActor
struct ProviderCardActions {
    let fixWorkflow: @MainActor (WorkflowRunDetail, WorkflowJob?, String?, NSView) -> PartsButton
    let visualPreview: @MainActor (DeploymentDetail, NSView) -> PartsButton
}
