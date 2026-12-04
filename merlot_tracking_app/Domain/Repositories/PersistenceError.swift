//
//  PersistenceError.swift
//  merlot_tracking_app
//

public enum PersistenceError: Error, Equatable {
    case readFailed
    case writeFailed
}
