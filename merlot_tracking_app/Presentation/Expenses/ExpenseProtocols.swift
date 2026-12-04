//
//  ExpenseProtocols.swift
//  merlot_tracking_app
//

import Foundation
import Domain

@MainActor
protocol ExpenseInteractorOutput: AnyObject {
    func interactorDidStartLoading()
    func interactor(_ interactor: ExpenseInteractor, didLoad expenses: [Expense], categories: [ExpenseCategory])
    func interactor(_ interactor: ExpenseInteractor, didSave expense: Expense)
    func interactor(_ interactor: ExpenseInteractor, didDeleteExpenseWithID id: UUID)
    func interactor(_ interactor: ExpenseInteractor, didFail error: Error)
}

enum ExpenseDateFilter: String, CaseIterable, Identifiable {
    case all
    case today
    case thisMonth
    case last30Days

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .all: MerlotTrackingAppStrings.DateFilter.all
        case .today: MerlotTrackingAppStrings.DateFilter.today
        case .thisMonth: MerlotTrackingAppStrings.DateFilter.thisMonth
        case .last30Days: MerlotTrackingAppStrings.DateFilter.last30Days
        }
    }

    func includes(_ date: Date, calendar: Calendar = .current, now: Date = .now) -> Bool {
        switch self {
        case .all:
            return true
        case .today:
            return calendar.isDate(date, inSameDayAs: now)
        case .thisMonth:
            return calendar.isDate(date, equalTo: now, toGranularity: .month)
        case .last30Days:
            guard let start = calendar.date(byAdding: .day, value: -30, to: now) else { return false }
            return date >= start && date <= now
        }
    }
}


enum ExpenseSortOption: String, CaseIterable, Identifiable {
    case dateNewest
    case dateOldest
    case amountHighest
    case amountLowest
    case title

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .dateNewest: MerlotTrackingAppStrings.Sort.dateNewest
        case .dateOldest: MerlotTrackingAppStrings.Sort.dateOldest
        case .amountHighest: MerlotTrackingAppStrings.Sort.amountHighest
        case .amountLowest: MerlotTrackingAppStrings.Sort.amountLowest
        case .title: MerlotTrackingAppStrings.Sort.title
        }
    }
}


struct ExpenseToast: Equatable {
    let title: String?
    let message: String
    let kind: AppToastKind
}


enum ExpenseViewState: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
}
