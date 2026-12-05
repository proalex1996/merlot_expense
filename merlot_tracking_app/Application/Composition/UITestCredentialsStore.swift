import Data
import Foundation

#if DEBUG
final class UITestCredentialsStore: CredentialsLocalDataSource, @unchecked Sendable {
    private let lock = NSLock()
    private var credentials: StoredCredentialsDTO?

    func load() throws -> StoredCredentialsDTO? {
        lock.lock()
        defer { lock.unlock() }
        return credentials
    }

    func save(_ credentials: StoredCredentialsDTO) throws {
        lock.lock()
        defer { lock.unlock() }
        self.credentials = credentials
    }
}
#endif
