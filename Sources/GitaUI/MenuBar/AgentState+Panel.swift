import GitaCore

extension AgentState {
    var panelColor: PanelColor {
        switch self {
        case .working: .accentText
        case .needsInput: .needsInputText
        case .done: .success
        case .idle: .secondary
        }
    }
}
