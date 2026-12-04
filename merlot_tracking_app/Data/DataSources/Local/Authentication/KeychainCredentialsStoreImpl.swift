//
//  KeychainCredentialsStoreImpl.swift
//  merlot_tracking_app
//

import Foundation
import Security
import Domain

public struct KeychainCredentialsStore: CredentialsLocalDataSource, Sendable {
    private let service: String
    private let account = "primary-user"

    public init(service: String = Bundle.main.bundleIdentifier ?? "merlot_tracking_app") {
        self.service = service
    }

    public func load() throws -> StoredCredentialsDTO? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw AuthError.secureStorageFailure
        }

        do {
            return try JSONDecoder().decode(StoredCredentialsDTO.self, from: data)
        } catch {
            throw AuthError.secureStorageFailure
        }
    }

    public func save(_ credentials: StoredCredentialsDTO) throws {
        guard let data = try? JSONEncoder().encode(credentials) else {
            throw AuthError.secureStorageFailure
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let updateAttributes: [String: Any] = [
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, updateAttributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            let addAttributes = query.merging(updateAttributes) { _, updated in updated }
            guard SecItemAdd(addAttributes as CFDictionary, nil) == errSecSuccess else {
                throw AuthError.secureStorageFailure
            }
            return
        }

        guard updateStatus == errSecSuccess else {
            throw AuthError.secureStorageFailure
        }
    }
}
