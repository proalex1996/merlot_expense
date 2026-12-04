public protocol CredentialsLocalDataSource: Sendable {
    func load() throws -> StoredCredentialsDTO?
    func save(_ credentials: StoredCredentialsDTO) throws
}
