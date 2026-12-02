import Foundation

public enum HistorySearchField: String, CaseIterable, Sendable {
    case message = "Message"
    case author = "Author"
    case path = "Path"
    case commit = "Commit"
}
