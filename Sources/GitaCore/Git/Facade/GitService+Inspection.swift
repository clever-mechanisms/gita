import Foundation

extension GitService {
    public func operationState() async throws -> GitOperationState? {
        try await inspection.operationState()
    }

    func requireNoOperation() async throws {
        try await inspection.requireNoOperation()
    }

    func unmergedIndex(path: String? = nil) async throws -> Data {
        try await inspection.unmergedIndex(path: path)
    }
}
