import AppKit
import GitaCore

extension PartsButton.Part {
    static func mark(_ state: AgentMarkState) -> Self {
        let side: CGFloat = 14
        return .accessory(
            PartsBadgeSlot(value: state, side: side) { previous in
                let mark = previous as? AgentMarkView ?? AgentMarkView(side: side)
                mark.agent = state
                return mark
            })
    }
}

extension SettingsForm {
    /// An agent's mark before its name.
    static func mark(_ label: NSTextField, tool: AgentTool) {
        label.attributedStringValue = AgentMarks.label(
            tool, tool.displayName, font: label.font ?? Theme.body, color: label.textColor ?? Theme.text)
        label.setAccessibilityLabel(tool.displayName)
    }
}
