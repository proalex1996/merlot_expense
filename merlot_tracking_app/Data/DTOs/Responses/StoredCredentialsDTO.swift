public struct StoredCredentialsDTO: Codable, Sendable {
    public let email: String
    public let passwordHash: String
    public let salt: String
    public let displayName: String
    public let passwordHashVersion: Int?

    public init(email: String, passwordHash: String, salt: String, displayName: String, passwordHashVersion: Int? = nil) {
        self.email = email
        self.passwordHash = passwordHash
        self.salt = salt
        self.displayName = displayName
        self.passwordHashVersion = passwordHashVersion
    }
}
