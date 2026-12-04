//
//  merlot_tracking_appTests.swift
//  merlot_tracking_appTests
//
//  Created by Tinh on 1/12/26.
//

import Foundation
import Data
import Domain
import Testing
@testable import merlot_tracking_app

struct merlot_tracking_appTests {
    @Test
    func currencyFormatterParsesOnlyPositiveIntegerDigits() {
        #expect(CurrencyFormatter.amount(from: "125000") == 125_000)
        #expect(CurrencyFormatter.amount(from: "125.000") == 125_000)
        #expect(CurrencyFormatter.amount(from: "125,000") == 125_000)

        for input in ["0", "12.34", "12,34", "-125000", "$125,000 VND", "12 500", "12a", ""] {
            #expect(CurrencyFormatter.amount(from: input) == nil, "Unexpected amount for \(input.debugDescription)")
        }
    }

    @Test
    func currencyFormatterGroupsDigitsForAmountEditing() {
        #expect(CurrencyFormatter.editingString(from: "125000") == "125.000")
        #expect(CurrencyFormatter.editingString(from: "1.250.000") == "1.250.000")
        #expect(CurrencyFormatter.editingString(from: "000125") == "125")
        #expect(CurrencyFormatter.editingString(from: "12a5") == "125")
        #expect(CurrencyFormatter.editingString(from: "") == "")
    }

    @Test
    func currencyFormatterUsesVietnameseDongWithNoFractionDigits() {
        let formatted = CurrencyFormatter.string(from: 125_000.25)
        let normalized = formatted
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")

        #expect(normalized == "125.000 ₫")
    }

    @Test
    func saveExpenseUseCaseTrimsInputAndPersistsExpense() async throws {
        let repository = StubExpenseRepository()
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let category = ExpenseCategory(name: "Food")
        let useCase = DefaultSaveExpenseUseCase(repository: repository)

        let expense = try await useCase.execute(
            ExpenseDraft(
                title: "  Lunch  ",
                date: Date(),
                amount: 25,
                category: category,
                location: "Office",
                notes: "Team lunch"
            ),
            for: user
        )

        #expect(expense.title == "Lunch")
        #expect(repository.expenses.count == 1)
        #expect(repository.expenses.first?.id == expense.id)
    }

    @Test
    func saveExpenseUseCaseRejectsInvalidAmount() async throws {
        let repository = StubExpenseRepository()
        let useCase = DefaultSaveExpenseUseCase(repository: repository)
        let draft = ExpenseDraft(
            title: "Invalid",
            date: Date(),
            amount: 0,
            category: ExpenseCategory(name: "Other"),
            location: "",
            notes: ""
        )

        do {
            _ = try await useCase.execute(
                draft,
                for: AppUser(email: "test@example.com", displayName: "Test User")
            )
            Issue.record("Expected invalid amount validation to fail")
        } catch let error as ExpenseValidationError {
            #expect(error == .invalidAmount)
        }
    }

    @Test
    func saveExpenseUseCaseRejectsMissingTitleFutureDateAndMissingCategory() async throws {
        let repository = StubExpenseRepository()
        let useCase = DefaultSaveExpenseUseCase(repository: repository)
        let user = AppUser(email: "test@example.com", displayName: "Test User")

        await #expect(throws: ExpenseValidationError.emptyTitle) {
            try await useCase.execute(
                ExpenseDraft(title: "   ", date: Date(), amount: 10, category: ExpenseCategory(name: "Food"), location: "", notes: ""),
                for: user
            )
        }
        await #expect(throws: ExpenseValidationError.dateInFuture) {
            try await useCase.execute(
                ExpenseDraft(title: "Future", date: Date().addingTimeInterval(60), amount: 10, category: ExpenseCategory(name: "Food"), location: "", notes: ""),
                for: user
            )
        }
        await #expect(throws: ExpenseValidationError.missingCategory) {
            try await useCase.execute(
                ExpenseDraft(title: "No category", date: Date(), amount: 10, category: nil, location: "", notes: ""),
                for: user
            )
        }
    }

    @Test
    func expenseRepositorySupportsEditAndDelete() async throws {
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let repository = ExpenseRepositoryImpl(dataSource: UserDefaultsExpenseDataSource(defaults: defaults))
        let category = ExpenseCategory(name: "Food")
        let original = try await DefaultSaveExpenseUseCase(repository: repository).execute(
            ExpenseDraft(title: "Lunch", date: Date(), amount: 100, category: category, location: "Office", notes: ""),
            for: user
        )
        let edited = try await DefaultSaveExpenseUseCase(repository: repository).execute(
            ExpenseDraft(id: original.id, title: "Dinner", date: original.date, amount: 250, category: category, location: "Home", notes: "Updated"),
            for: user
        )
        #expect(try await repository.fetch(for: user) == [edited])

        try await DefaultDeleteExpenseUseCase(repository: repository).execute(id: edited.id, for: user)
        #expect(try await repository.fetch(for: user).isEmpty)
    }

    @Test
    func dateFiltersMatchExpectedCalendarWindows() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_735_732_800)
        let today = now.addingTimeInterval(-60 * 60)
        let lastMonth = now.addingTimeInterval(-60 * 60 * 24 * 31)

        #expect(ExpenseDateFilter.all.includes(lastMonth, calendar: calendar, now: now))
        #expect(ExpenseDateFilter.today.includes(today, calendar: calendar, now: now))
        #expect(!ExpenseDateFilter.today.includes(lastMonth, calendar: calendar, now: now))
        #expect(ExpenseDateFilter.thisMonth.includes(today, calendar: calendar, now: now))
        #expect(!ExpenseDateFilter.thisMonth.includes(lastMonth, calendar: calendar, now: now))
        #expect(ExpenseDateFilter.last30Days.includes(today, calendar: calendar, now: now))
        #expect(!ExpenseDateFilter.last30Days.includes(lastMonth, calendar: calendar, now: now))
    }

    @Test
    func saveExpenseUseCaseAllowsUnchangedFractionalEditOnly() async throws {
        let expenseID = UUID()
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let category = ExpenseCategory(name: "Food")
        let date = Date()
        let fractionalAmount: Decimal = 25.50
        let repository = StubExpenseRepository(expenses: [
            Expense(
                id: expenseID,
                title: "Existing",
                date: date,
                amount: fractionalAmount,
                category: category,
                location: "",
                notes: ""
            )
        ])
        let useCase = DefaultSaveExpenseUseCase(repository: repository)

        await #expect(throws: ExpenseValidationError.invalidAmount) {
            try await useCase.execute(
                ExpenseDraft(
                    title: "New expense",
                    date: date,
                    amount: fractionalAmount,
                    category: category,
                    location: "",
                    notes: ""
                ),
                for: user
            )
        }

        let edited = try await useCase.execute(
            ExpenseDraft(
                id: expenseID,
                title: "Updated title",
                date: date,
                amount: fractionalAmount,
                category: category,
                location: "",
                notes: ""
            ),
            for: user
        )
        #expect(edited.id == expenseID)
        #expect(edited.title == "Updated title")
        #expect(edited.amount == fractionalAmount)

        await #expect(throws: ExpenseValidationError.invalidAmount) {
            try await useCase.execute(
                ExpenseDraft(
                    id: expenseID,
                    title: "Updated title",
                    date: date,
                    amount: 25.75,
                    category: category,
                    location: "",
                    notes: ""
                ),
                for: user
            )
        }
        #expect(try await repository.fetch(for: user) == [edited])
    }

    @Test
    func localAuthStoresSessionSeparatelyFromCredentials() async throws {
        let credentialsStore = InMemoryCredentialsStore()
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        let repository = AuthRepositoryImpl(credentialsStore: credentialsStore, defaults: defaults)

        let user = try await repository.register(
            email: "User@Example.com",
            password: "password123",
            displayName: "Test User"
        )
        #expect(user.email == "user@example.com")
        #expect(try await repository.currentUser()?.email == user.email)
        #expect(try await repository.currentUser()?.displayName == user.displayName)

        try await repository.logout()
        #expect(try await repository.currentUser() == nil)
        #expect(credentialsStore.credentials != nil)
    }

    @Test
    func createCategoryUseCaseRejectsCaseInsensitiveDuplicates() async throws {
        let repository = StubCategoryRepository(categories: [ExpenseCategory(name: "Food")])
        let useCase = DefaultCreateCategoryUseCase(repository: repository)

        do {
            _ = try await useCase.execute(
                name: " food ",
                for: AppUser(email: "test@example.com", displayName: "Test User")
            )
            Issue.record("Expected duplicate category validation to fail")
        } catch let error as CategoryValidationError {
            #expect(error == .duplicateName)
        }
    }

    @Test
    func renameCategoryRetainsIdentityAndRejectsInvalidNames() async throws {
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let repository = CategoryRepositoryImpl(dataSource: UserDefaultsCategoryDataSource(defaults: defaults))
        let create = DefaultCreateCategoryUseCase(repository: repository)
        let rename = DefaultRenameCategoryUseCase(repository: repository)
        let travel = try await create.execute(name: "Travel", for: user)

        let renamed = try await rename.execute(id: travel.id, name: "  TRAVEL\n", for: user)
        #expect(renamed == ExpenseCategory(id: travel.id, name: "TRAVEL", isCustom: true))

        await #expect(throws: CategoryValidationError.duplicateName) {
            try await rename.execute(id: travel.id, name: " food ", for: user)
        }
        await #expect(throws: CategoryValidationError.emptyName) {
            try await rename.execute(id: travel.id, name: " \n ", for: user)
        }
        await #expect(throws: CategoryValidationError.nameTooLong) {
            try await rename.execute(id: travel.id, name: String(repeating: "a", count: 31), for: user)
        }

        let reloaded = CategoryRepositoryImpl(dataSource: UserDefaultsCategoryDataSource(defaults: defaults))
        let savedCategories = try await reloaded.fetch(for: user)
        #expect(savedCategories.first(where: { $0.id == travel.id }) == renamed)
    }

    @Test
    func deleteCategoryProtectsDefaultsAndPreservesExpenses() async throws {
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let categoryRepository = CategoryRepositoryImpl(dataSource: UserDefaultsCategoryDataSource(defaults: defaults))
        let expenseRepository = ExpenseRepositoryImpl(dataSource: UserDefaultsExpenseDataSource(defaults: defaults))
        let create = DefaultCreateCategoryUseCase(repository: categoryRepository)
        let rename = DefaultRenameCategoryUseCase(repository: categoryRepository)
        let delete = DefaultDeleteCategoryUseCase(
            repository: categoryRepository,
            expenseRepository: expenseRepository
        )

        let defaultsForUser = try await categoryRepository.fetch(for: user)
        let builtIn = try #require(defaultsForUser.first)
        await #expect(throws: CategoryValidationError.protectedCategory) {
            try await rename.execute(id: builtIn.id, name: "Groceries", for: user)
        }
        await #expect(throws: CategoryValidationError.protectedCategory) {
            try await delete.execute(id: builtIn.id, for: user)
        }

        let travel = try await create.execute(name: "Travel", for: user)
        let expense = try await DefaultSaveExpenseUseCase(repository: expenseRepository).execute(
            ExpenseDraft(title: "Train", date: Date(), amount: 25, category: travel, location: "", notes: ""),
            for: user
        )
        let renamed = try await rename.execute(id: travel.id, name: "Trips", for: user)

        await #expect(throws: CategoryValidationError.inUse) {
            try await delete.execute(id: travel.id, for: user)
        }
        #expect(try await categoryRepository.fetch(for: user) == defaultsForUser + [renamed])
        #expect(try await expenseRepository.fetch(for: user) == [expense])

        try await expenseRepository.delete(id: expense.id, for: user)
        try await delete.execute(id: travel.id, for: user)
        #expect(try await categoryRepository.fetch(for: user) == defaultsForUser)
        await #expect(throws: CategoryValidationError.notFound) {
            try await delete.execute(id: travel.id, for: user)
        }
    }

    @Test
    func concurrentCategoryCreatesRetainEveryCategory() async throws {
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let repository = CategoryRepositoryImpl(dataSource: UserDefaultsCategoryDataSource(defaults: defaults))
        let create = DefaultCreateCategoryUseCase(repository: repository)
        let names = (0..<12).map { "Category \($0)" }

        try await withThrowingTaskGroup(of: Void.self) { group in
            for name in names {
                group.addTask { _ = try await create.execute(name: name, for: user) }
            }
            try await group.waitForAll()
        }

        let categories = try await repository.fetch(for: user)
        #expect(Set(categories.filter(\.isCustom).map(\.name)) == Set(names))
    }

    @Test @MainActor
    func expenseRouterEmitsLogoutRoute() {
        let router = ExpenseRouter()
        var receivedRoute: ExpenseRoute?
        router.onRoute = { receivedRoute = $0 }

        router.logout()

        if case .loggedOut = receivedRoute {
            #expect(true)
        } else {
            Issue.record("Expected logout route")
        }
    }
}

private final class StubExpenseRepository: ExpenseRepository, @unchecked Sendable {
    private(set) var expenses: [Expense]

    init(expenses: [Expense] = []) {
        self.expenses = expenses
    }

    func fetch(for user: AppUser) async throws -> [Expense] {
        expenses
    }

    func save(_ expense: Expense, for user: AppUser) async throws {
        if let index = expenses.firstIndex(where: { $0.id == expense.id }) {
            expenses[index] = expense
        } else {
            expenses.append(expense)
        }
    }

    func delete(id: UUID, for user: AppUser) async throws {
        expenses.removeAll { $0.id == id }
    }
}

private final class StubCategoryRepository: CategoryRepository, @unchecked Sendable {
    private var categories: [ExpenseCategory]

    init(categories: [ExpenseCategory]) {
        self.categories = categories
    }

    func fetch(for user: AppUser) async throws -> [ExpenseCategory] {
        categories
    }

    func create(_ category: ExpenseCategory, for user: AppUser) async throws {
        categories.append(category)
    }

    func rename(id: UUID, name: String, for user: AppUser) async throws -> ExpenseCategory {
        guard let index = categories.firstIndex(where: { $0.id == id }) else {
            throw CategoryValidationError.notFound
        }
        let renamed = ExpenseCategory(id: id, name: name, isCustom: categories[index].isCustom)
        categories[index] = renamed
        return renamed
    }

    func delete(id: UUID, for user: AppUser) async throws {
        categories.removeAll { $0.id == id }
    }
}

private final class InMemoryCredentialsStore: CredentialsLocalDataSource {
    private(set) var credentials: StoredCredentialsDTO?

    func load() throws -> StoredCredentialsDTO? {
        credentials
    }

    func save(_ credentials: StoredCredentialsDTO) throws {
        self.credentials = credentials
    }
}
