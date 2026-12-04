//
//  AppUser.swift
//  merlot_tracking_app
//

public struct AppUser: Codable, Equatable, Hashable, Sendable {
    public let email: String
    public let displayName: String

    public init(email: String, displayName: String) {
        self.email = email
        self.displayName = displayName
    }
}
