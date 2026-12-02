import Foundation
import GitaCore

extension VercelSignals.Platform {
    /// "Partially Degraded Service · Builds" for the health line.
    var healthSummary: String {
        let incident = incidents.first
        let title = incident?.name ?? (self.summary.isEmpty ? String(localized: "Degraded") : self.summary)
        let components = incident?.components.prefix(2).joined(separator: ", ")
        return [title, components].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: " · ")
    }
}
