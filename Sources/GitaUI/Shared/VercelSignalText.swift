import Foundation

/// Words for the Vercel signals, shared by the commit detail, the history chips,
/// notifications and the health line.
@MainActor
enum VercelSignalText {
    static func alertType(_ type: String?) -> String {
        switch type?.lowercased() {
        case "error_anomaly": String(localized: "Error anomaly")
        case "usage_anomaly": String(localized: "Usage anomaly")
        case "custom_alert": String(localized: "Custom alert")
        default: String(localized: "Alert")
        }
    }
}
