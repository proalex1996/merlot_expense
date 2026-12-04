//
//  AuthRepositoryImpl.swift
//  merlot_tracking_app
//

import CommonCrypto
import CryptoKit
import Foundation
import Domain

public actor AuthRepositoryImpl: AuthRepository {
    private static let currentPasswordHashVersion = 2

    private let credentialsStore: CredentialsLocalDataSource
    private let defaults: UserDefaults
    private let activeEmailKey = "auth.activeEmail"

    public init(
        credentialsStore: CredentialsLocalDataSource = KeychainCredentialsStore(),
        defaults: UserDefaults = .standard
    ) {
        self.credentialsStore = credentialsStore
        self.defaults = defaults
    }

    public func register(email: String, password: String, displayName: String) async throws -> AppUser {
        let normalizedEmail = try validateEmail(email)
        let normalizedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else { throw AuthError.emptyDisplayName }
        try validatePassword(password)

        if try credentialsStore.load() != nil {
            throw AuthError.userAlreadyExists
        }

        let salt = UUID().uuidString
        let credentials = StoredCredentialsDTO(
            email: normalizedEmail,
            passwordHash: try Self.derivePasswordHash(password, salt: salt),
            salt: salt,
            displayName: normalizedName,
            passwordHashVersion: Self.currentPasswordHashVersion
        )
        try credentialsStore.save(credentials)
        defaults.set(normalizedEmail, forKey: activeEmailKey)
        return AppUser(email: normalizedEmail, displayName: normalizedName)
    }

    public func login(email: String, password: String) async throws -> AppUser {
        let normalizedEmail = try validateEmail(email)
        try validatePassword(password)

        guard let credentials = try credentialsStore.load(),
              credentials.email == normalizedEmail,
              try Self.matches(password, credentials: credentials) else {
            throw AuthError.invalidCredentials
        }

        if credentials.passwordHashVersion == nil {
            let upgradedSalt = UUID().uuidString
            let upgradedCredentials = StoredCredentialsDTO(
                email: credentials.email,
                passwordHash: try Self.derivePasswordHash(password, salt: upgradedSalt),
                salt: upgradedSalt,
                displayName: credentials.displayName,
                passwordHashVersion: Self.currentPasswordHashVersion
            )
            try credentialsStore.save(upgradedCredentials)
        }

        defaults.set(normalizedEmail, forKey: activeEmailKey)
        return AppUser(email: credentials.email, displayName: credentials.displayName)
    }

    public func logout() async throws {
        defaults.removeObject(forKey: activeEmailKey)
    }

    public func currentUser() async throws -> AppUser? {
        guard let activeEmail = defaults.string(forKey: activeEmailKey),
              let credentials = try credentialsStore.load(),
              credentials.email == activeEmail else {
            return nil
        }
        return AppUser(email: credentials.email, displayName: credentials.displayName)
    }
}

private extension AuthRepositoryImpl {
    func validateEmail(_ email: String) throws -> String {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { throw AuthError.emptyEmail }

        let emailPattern = #"^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$"#
        guard normalized.range(of: emailPattern, options: [.regularExpression, .caseInsensitive]) != nil else {
            throw AuthError.invalidEmail
        }
        return normalized
    }

    func validatePassword(_ password: String) throws {
        guard !password.isEmpty else { throw AuthError.emptyPassword }
        guard password.count >= 8 else { throw AuthError.weakPassword }
    }

    static func matches(_ password: String, credentials: StoredCredentialsDTO) throws -> Bool {
        let candidate: String
        switch credentials.passwordHashVersion {
        case Self.currentPasswordHashVersion:
            candidate = try derivePasswordHash(password, salt: credentials.salt)
        case nil:
            candidate = legacyHash(password, salt: credentials.salt)
        default:
            return false
        }

        return constantTimeEqual(candidate, credentials.passwordHash)
    }

    static func derivePasswordHash(_ password: String, salt: String) throws -> String {
        let passwordData = Data(password.utf8)
        let saltData = Data(salt.utf8)
        let iterations: UInt32 = 210_000
        var derivedKey = [UInt8](repeating: 0, count: 32)

        let status = passwordData.withUnsafeBytes { passwordBytes in
            saltData.withUnsafeBytes { saltBytes in
                derivedKey.withUnsafeMutableBufferPointer { keyBuffer in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.bindMemory(to: Int8.self).baseAddress,
                        passwordData.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress,
                        saltData.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        iterations,
                        keyBuffer.baseAddress,
                        keyBuffer.count
                    )
                }
            }
        }

        guard status == kCCSuccess else {
            throw AuthError.secureStorageFailure
        }

        return derivedKey.map { String(format: "%02x", $0) }.joined()
    }

    static func legacyHash(_ password: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + password).utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    static func constantTimeEqual(_ lhs: String, _ rhs: String) -> Bool {
        let lhsBytes = Array(lhs.utf8)
        let rhsBytes = Array(rhs.utf8)
        guard lhsBytes.count == rhsBytes.count else { return false }

        return zip(lhsBytes, rhsBytes).reduce(UInt8.zero) { difference, pair in
            difference | (pair.0 ^ pair.1)
        } == 0
    }
}
