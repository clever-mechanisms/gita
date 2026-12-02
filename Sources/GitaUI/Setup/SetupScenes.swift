import AppKit
import GitaCore

/// What `SetupStageView` draws: one small, fictional scene (`SetupScene`), from its step, how far the move into it
/// has come and the drafted choices. Drawing only; nothing is read. A flipped context (y down) is assumed.
@MainActor
enum SetupScenes {
    /// One frame of a scene.
    struct Frame {
        var scene: SetupScene
        var step: Int
        /// The eased move into `step`, 0…1.
        var progress: CGFloat
        var choices: SetupChoices
        var rect: NSRect
    }

    static func draw(_ frame: Frame) {
        switch frame.scene {
        case .history: drawHistory(frame)
        case .pullRequests: drawStatus(frame, compact: true)
        case .status: drawStatus(frame, compact: false)
        case .agents: drawAgents(frame)
        case .menuBar: drawMenuBar(frame)
        case .details: drawDetails(frame)
        case .zoom: drawZoom(frame)
        case .collapse, .squash: drawMerge(frame)
        }
    }

    // MARK: Settings played off and on

    /// How far the scene's setting is drawn on at `frame`, 0…1: it starts on the drafted value, then shows the other.
    static func amount(_ frame: Frame) -> CGFloat {
        let target: CGFloat = isOn(frame) ? 1 : 0
        return (1 - target) + (2 * target - 1) * frame.progress
    }
    /// The state the scene shows (or moves into) at `frame`.
    static func isOn(_ frame: Frame) -> Bool {
        guard let preference = frame.scene.preference else { return true }
        return (frame.step % 2 == 0) == frame.choices[preference]
    }

    // MARK: The sample history

    /// The fictional repository the scenes share: a branch in progress, a merged pull request with its branch, and
    /// the release they grew from.
    static var sampleHistory: [SceneGraph.Commit] {
        [
            SceneGraph.Commit(
                id: "navigation", subject: String(localized: "Polish repository navigation"), parents: ["tabs"],
                labels: ["navigation"], isHead: true),
            SceneGraph.Commit(
                id: "tabs", subject: String(localized: "Keyboard shortcuts for tabs"), parents: ["pull-request"]),
            SceneGraph.Commit(
                id: "pull-request", subject: String(localized: "Merge pull request #22"),
                parents: ["sidebar", "search-tests"], labels: ["main"]),
            SceneGraph.Commit(id: "search-tests", subject: String(localized: "Search tests"), parents: ["index"]),
            SceneGraph.Commit(id: "index", subject: String(localized: "Search index"), parents: ["sidebar"]),
            SceneGraph.Commit(
                id: "sidebar", subject: String(localized: "Fix the sidebar filter"), parents: ["release"]),
            SceneGraph.Commit(
                id: "release", subject: String(localized: "Release 0.9"), parents: ["older"], labels: ["v0.9"]),
        ]
    }

    /// The sample history clipped to `rect` and drawn at `scale` (1 is 100%), as the history's zoom draws it.
    static func sampleGraph(
        in rect: NSRect, scale: CGFloat = 1, rowHeight: CGFloat = SceneGraph.rowHeight,
        subjectsEnd: CGFloat? = nil, alpha: (Int) -> CGFloat = { _ in 1 }
    ) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: rect).addClip()
        let context = NSGraphicsContext.current?.cgContext
        context?.translateBy(x: rect.minX, y: rect.minY)
        context?.scaleBy(x: scale, y: scale)
        let local = NSRect(x: 0, y: 0, width: rect.width / scale, height: rect.height / scale)
        SceneGraph.draw(
            SceneGraph.layout(
                sampleHistory, in: local, rowHeight: rowHeight,
                subjectsEnd: subjectsEnd.map { ($0 - rect.minX) / scale }),
            alpha: alpha)
        NSGraphicsContext.restoreGraphicsState()
    }
}
