import Foundation

public struct CommitDistance: Equatable, Sendable {
    public var behind: Int
    public var ahead: Int

    public var total: Int { behind + ahead }
    public var isLinear: Bool { behind == 0 || ahead == 0 }

    public init(behind: Int, ahead: Int) {
        self.behind = behind
        self.ahead = ahead
    }
}
