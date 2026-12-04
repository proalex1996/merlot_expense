//
//  DomainErrorLocalization.swift
//  merlot_tracking_app
//

import Foundation
import Domain

extension AuthError: @retroactive LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyEmail: MerlotTrackingAppStrings.Error.Auth.emptyEmail
        case .invalidEmail: MerlotTrackingAppStrings.Error.Auth.invalidEmail
        case .emptyPassword: MerlotTrackingAppStrings.Error.Auth.emptyPassword
        case .weakPassword: MerlotTrackingAppStrings.Error.Auth.weakPassword
        case .emptyDisplayName: MerlotTrackingAppStrings.Error.Auth.emptyDisplayName
        case .userAlreadyExists: MerlotTrackingAppStrings.Error.Auth.userAlreadyExists
        case .invalidCredentials: MerlotTrackingAppStrings.Error.Auth.invalidCredentials
        case .secureStorageFailure: MerlotTrackingAppStrings.Error.Auth.secureStorageFailure
        }
    }
}

extension PersistenceError: @retroactive LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .readFailed: MerlotTrackingAppStrings.Error.Persistence.readFailed
        case .writeFailed: MerlotTrackingAppStrings.Error.Persistence.writeFailed
        }
    }
}

extension ExpenseValidationError: @retroactive LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyTitle: MerlotTrackingAppStrings.Error.Expense.emptyTitle
        case .titleTooLong: MerlotTrackingAppStrings.Error.Expense.titleTooLong
        case .invalidAmount: MerlotTrackingAppStrings.Error.Expense.invalidAmount
        case .dateInFuture: MerlotTrackingAppStrings.Error.Expense.dateInFuture
        case .missingCategory: MerlotTrackingAppStrings.Error.Expense.missingCategory
        case .locationTooLong: MerlotTrackingAppStrings.Error.Expense.locationTooLong
        case .notesTooLong: MerlotTrackingAppStrings.Error.Expense.notesTooLong
        }
    }
}

extension CategoryValidationError: @retroactive LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyName: MerlotTrackingAppStrings.Error.Category.emptyName
        case .nameTooLong: MerlotTrackingAppStrings.Error.Category.nameTooLong
        case .duplicateName: MerlotTrackingAppStrings.Error.Category.duplicateName
        case .notFound: MerlotTrackingAppStrings.Error.Category.notFound
        case .protectedCategory: MerlotTrackingAppStrings.Error.Category.protectedCategory
        case .inUse: MerlotTrackingAppStrings.Error.Category.inUse
        }
    }
}
