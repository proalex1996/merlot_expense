//
//  ExpensePresenter.swift
//  merlot_tracking_app
//

import Combine
import Foundation
import Domain

@MainActor
final class ExpensePresenter: ObservableObject, ExpenseInteractorOutput {
    @Published private(set) var state: ExpenseViewState = .idle
    @Published private(set) var expenses: [Expense] = []
    @Published private(set) var categories: [ExpenseCategory] = []
    @Published var searchText = ""
    @Published var selectedCategoryID: UUID?
    @Published var sortOption: ExpenseSortOption = .dateNewest
    @Published var dateFilter: ExpenseDateFilter = .all
    @Published var isPresentingForm = false
    @Published var isPresentingCategories = false
    @Published private(set) var editingExpense: Expense?
    @Published private(set) var errorMessage: String?
    @Published private(set) var toast: ExpenseToast?

    // Form state belongs to the Presenter so the reusable AppFormView only renders bindings.
    @Published var draftTitle = ""
    @Published var draftDate = Date()
    @Published var draftAmountText = ""
    @Published var draftCategoryID: UUID?
    @Published var draftLocation = ""
    @Published var draftNotes = ""

    let user: AppUser
    let router: ExpenseRouter
    private let interactor: ExpenseInteractor
    private var hasLoaded = false

    init(user: AppUser, interactor: ExpenseInteractor, router: ExpenseRouter) {
        self.user = user
        self.interactor = interactor
        self.router = router
        interactor.output = self
    }

    var visibleExpenses: [Expense] {
        let filtered = expenses.filter { expense in
            let matchesSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || expense.title.localizedCaseInsensitiveContains(searchText)
                || expense.location.localizedCaseInsensitiveContains(searchText)
                || expense.notes.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategoryID == nil || expense.category.id == selectedCategoryID
            let matchesDate = dateFilter.includes(expense.date)
            return matchesSearch && matchesCategory && matchesDate
        }

        switch sortOption {
        case .dateNewest:
            return filtered.sorted { $0.date > $1.date }
        case .dateOldest:
            return filtered.sorted { $0.date < $1.date }
        case .amountHighest:
            return filtered.sorted { $0.amount > $1.amount }
        case .amountLowest:
            return filtered.sorted { $0.amount < $1.amount }
        case .title:
            return filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        }
    }

    var totalAmount: Decimal {
        expenses.reduce(.zero) { $0 + $1.amount }
    }

    var monthlyAmount: Decimal {
        let calendar = Calendar.current
        return expenses
            .filter { calendar.isDate($0.date, equalTo: .now, toGranularity: .month) }
            .reduce(.zero) { $0 + $1.amount }
    }

    var isEmpty: Bool {
        expenses.isEmpty
    }

    func onAppear() {
        guard !hasLoaded else { return }
        interactor.load()
    }

    func refresh() {
        interactor.load()
    }

    func beginCreatingExpense() {
        clearError()
        editingExpense = nil
        resetDraft()
        isPresentingForm = true
    }

    func beginEditing(_ expense: Expense) {
        clearError()
        editingExpense = expense
        loadDraft(from: expense)
        isPresentingForm = true
    }

    func saveDraft() {
        clearError()
        let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            errorMessage = ExpenseValidationError.emptyTitle.localizedDescription
            return
        }
        guard title.count <= 80 else {
            errorMessage = ExpenseValidationError.titleTooLong.localizedDescription
            return
        }
        let input = draftAmountText.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount: Decimal?
        if let previous = editingExpense?.amount, input == NSDecimalNumber(decimal: previous).stringValue {
            amount = previous
        } else {
            amount = CurrencyFormatter.amount(from: input)
        }
        guard let amount else {
            errorMessage = ExpenseValidationError.invalidAmount.localizedDescription
            return
        }

        let category = categories.first { $0.id == draftCategoryID }
        interactor.save(
            ExpenseDraft(
                id: editingExpense?.id,
                title: draftTitle,
                date: draftDate,
                amount: amount,
                category: category,
                location: draftLocation,
                notes: draftNotes
            )
        )
    }

    func delete(_ expense: Expense) {
        interactor.delete(id: expense.id)
    }

    func category(for expense: Expense) -> ExpenseCategory {
        categories.first { $0.id == expense.category.id } ?? expense.category
    }

    func saveCategory(named name: String, editing category: ExpenseCategory?) async throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let matchesDisplayedName = categories.contains { existing in
            existing.id != category?.id
                && categoryDisplayName(for: existing).localizedCaseInsensitiveCompare(trimmedName) == .orderedSame
        }
        if matchesDisplayedName {
            throw CategoryValidationError.duplicateName
        }

        let savedCategory: ExpenseCategory
        if let category {
            savedCategory = try await interactor.renameCategory(id: category.id, to: trimmedName)
        } else {
            savedCategory = try await interactor.createCategory(named: trimmedName)
        }
        if let index = categories.firstIndex(where: { $0.id == savedCategory.id }) {
            categories[index] = savedCategory
        } else {
            categories.append(savedCategory)
        }
    }

    func deleteCategory(_ category: ExpenseCategory) async throws {
        try await interactor.deleteCategory(id: category.id)
        categories.removeAll { $0.id == category.id }
        if selectedCategoryID == category.id {
            selectedCategoryID = nil
        }
    }

    func clearError() {
        errorMessage = nil
    }

    func clearToast() {
        toast = nil
    }

    func showToast(message: String) {
        toast = ExpenseToast(title: nil, message: message, kind: .danger)
    }

    func logout() {
        router.logout()
    }

    private func resetDraft() {
        draftTitle = ""
        draftDate = Date()
        draftAmountText = ""
        draftCategoryID = categories.first?.id
        draftLocation = ""
        draftNotes = ""
    }

    private func loadDraft(from expense: Expense) {
        draftTitle = expense.title
        draftDate = expense.date
        let rawAmount = NSDecimalNumber(decimal: expense.amount).stringValue
        var amount = expense.amount
        var wholeAmount = Decimal.zero
        NSDecimalRound(&wholeAmount, &amount, 0, .down)
        draftAmountText = expense.amount == wholeAmount
            ? CurrencyFormatter.editingString(from: rawAmount)
            : rawAmount
        draftCategoryID = expense.category.id
        draftLocation = expense.location
        draftNotes = expense.notes
    }

    func interactorDidStartLoading() {
        state = .loading
        errorMessage = nil
    }

    func interactor(_ interactor: ExpenseInteractor, didLoad expenses: [Expense], categories: [ExpenseCategory]) {
        self.expenses = expenses
        self.categories = categories
        if let selectedCategoryID, !categories.contains(where: { $0.id == selectedCategoryID }) {
            self.selectedCategoryID = nil
        }
        hasLoaded = true
        state = .loaded
        errorMessage = nil
    }

    func interactor(_ interactor: ExpenseInteractor, didSave expense: Expense) {
        if let index = expenses.firstIndex(where: { $0.id == expense.id }) {
            expenses[index] = expense
        } else {
            expenses.append(expense)
        }
        state = .loaded
        errorMessage = nil
        isPresentingForm = false
        toast = ExpenseToast(title: MerlotTrackingAppStrings.Expenses.saved, message: MerlotTrackingAppStrings.Expenses.savedConfirmation, kind: .success)
    }

    func interactor(_ interactor: ExpenseInteractor, didDeleteExpenseWithID id: UUID) {
        expenses.removeAll { $0.id == id }
        state = .loaded
        errorMessage = nil
        toast = ExpenseToast(title: nil, message: MerlotTrackingAppStrings.Expenses.deleted, kind: .success)
    }

    func interactor(_ interactor: ExpenseInteractor, didFail error: Error) {
        if state == .loading {
            state = .failed(error.localizedDescription)
        } else if isPresentingForm {
            errorMessage = error.localizedDescription
        } else {
            toast = ExpenseToast(title: nil, message: error.localizedDescription, kind: .danger)
        }
    }
}
