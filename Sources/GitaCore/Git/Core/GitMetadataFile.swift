import Foundation
import GitaSupport

enum GitMetadataFile {
    static func read(_ url: URL, limit: Int = BoundedFile.metadataLimit) throws -> BoundedFile? {
        do { return try BoundedFile.read(url, limit: limit) } catch LocalFileError.changedDuringRead {
            throw GitError.operationChanged
        }
    }

    static func contents(_ url: URL, limit: Int = BoundedFile.metadataLimit) throws -> Data? {
        try read(url, limit: limit)?.data
    }
}

enum GitDirectoryWalk {
    static func openParent(root: URL, path: String, create: Bool) throws -> Int32? {
        do { return try SafeDirectoryWalk.openParent(root: root, path: path, create: create) } catch LocalFileError
            .invalidPath
        { throw GitError.invalidPath }
    }
}
