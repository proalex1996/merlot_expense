//
//  AuthError.swift
//  merlot_tracking_app
//

public enum AuthError: Error, Equatable {
    case emptyEmail
    case invalidEmail
    case emptyPassword
    case weakPassword
    case emptyDisplayName
    case userAlreadyExists
    case invalidCredentials
    case secureStorageFailure
}
