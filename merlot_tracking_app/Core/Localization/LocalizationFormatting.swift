import Foundation
import Domain

func categoryDisplayName(for category: ExpenseCategory) -> String {
    guard !category.isCustom, let kind = ExpenseCategoryKind(rawValue: category.name.lowercased()) else {
        return category.name
    }
    return switch kind {
    case .food: MerlotTrackingAppStrings.Category.food
    case .transportation: MerlotTrackingAppStrings.Category.transportation
    case .entertainment: MerlotTrackingAppStrings.Category.entertainment
    case .utilities: MerlotTrackingAppStrings.Category.utilities
    case .shopping: MerlotTrackingAppStrings.Category.shopping
    case .other: MerlotTrackingAppStrings.Category.other
    }
}

func localizedExpenseCount(_ count: Int) -> String {
    let unit = count == 1
        ? MerlotTrackingAppStrings.Expenses.expense
        : MerlotTrackingAppStrings.Expenses.expenses
    return "\(count) \(unit)"
}
