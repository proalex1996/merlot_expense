//
//  ExpenseCategoryKind.swift
//  merlot_tracking_app
//

public enum ExpenseCategoryKind: String, Codable, CaseIterable, Sendable {
    case food
    case transportation
    case entertainment
    case utilities
    case shopping
    case other
}
