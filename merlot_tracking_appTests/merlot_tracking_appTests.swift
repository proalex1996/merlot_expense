//
//  merlot_tracking_appTests.swift
//  merlot_tracking_appTests
//
//  Created by Tinh on 1/12/26.
//

import Foundation
import CryptoKit
import Security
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
    func saveExpenseUseCaseRejectsOverlongTitleLocationAndNotes() async throws {
        let useCase = DefaultSaveExpenseUseCase(repository: StubExpenseRepository())
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let category = ExpenseCategory(name: "Food")
        let date = Date()

        await #expect(throws: ExpenseValidationError.titleTooLong) {
            try await useCase.execute(
                ExpenseDraft(title: String(repeating: "T", count: 81), date: date, amount: 10, category: category, location: "", notes: ""),
                for: user
            )
        }
        await #expect(throws: ExpenseValidationError.locationTooLong) {
            try await useCase.execute(
                ExpenseDraft(title: "Valid", date: date, amount: 10, category: category, location: String(repeating: "L", count: 121), notes: ""),
                for: user
            )
        }
        await #expect(throws: ExpenseValidationError.notesTooLong) {
            try await useCase.execute(
                ExpenseDraft(title: "Valid", date: date, amount: 10, category: category, location: "", notes: String(repeating: "N", count: 501)),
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

        let loggedIn = try await repository.login(email: "USER@example.com", password: "password123")
        #expect(loggedIn == user)
        await #expect(throws: AuthError.invalidCredentials) {
            try await repository.login(email: "user@example.com", password: "wrong-password")
        }
        await #expect(throws: AuthError.userAlreadyExists) {
            try await repository.register(email: "user@example.com", password: "password123", displayName: "Duplicate")
        }
    }

    @Test
    func keychainCredentialsStoreLoadsAddsAndUpdatesCredentials() throws {
        let service = "merlot_tracking_appTests.\(UUID().uuidString)"
        let store = KeychainCredentialsStore(service: service)
        let cleanupQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "primary-user"
        ]
        defer { SecItemDelete(cleanupQuery as CFDictionary) }

        #expect(try store.load() == nil)
        let first = StoredCredentialsDTO(
            email: "test@example.com",
            passwordHash: "first-hash",
            salt: "first-salt",
            displayName: "First User",
            passwordHashVersion: 2
        )
        try store.save(first)

        let added = try #require(try store.load())
        #expect(added.email == first.email)
        #expect(added.displayName == first.displayName)
        #expect(added.passwordHash == first.passwordHash)

        let updated = StoredCredentialsDTO(
            email: first.email,
            passwordHash: "updated-hash",
            salt: "updated-salt",
            displayName: "Updated User",
            passwordHashVersion: 2
        )
        try store.save(updated)
        let loadedUpdate = try #require(try store.load())
        #expect(loadedUpdate.passwordHash == updated.passwordHash)
        #expect(loadedUpdate.displayName == updated.displayName)
    }

    @Test
    func localDataSourcesReportCorruptPersistedPayloads() async throws {
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let user = AppUser(email: "test@example.com", displayName: "Test User")

        defaults.set(Data("not-json".utf8), forKey: "expenses.\(user.email)")
        let expenses = UserDefaultsExpenseDataSource(defaults: defaults)
        await #expect(throws: PersistenceError.readFailed) {
            try await expenses.fetch(for: user)
        }

        defaults.set(Data("not-json".utf8), forKey: "categories.\(user.email)")
        let categories = UserDefaultsCategoryDataSource(defaults: defaults)
        do {
            _ = try await categories.fetch(for: user)
            Issue.record("Expected corrupt category data to fail decoding")
        } catch let error as PersistenceError {
            #expect(error == .readFailed)
        }
    }

    @Test
    func authRepositoryRejectsInvalidRegistrationAndUpgradesLegacyPasswordHash() async throws {
        let credentialsStore = InMemoryCredentialsStore()
        let suiteName = "merlot_tracking_appTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let repository = AuthRepositoryImpl(credentialsStore: credentialsStore, defaults: defaults)

        await #expect(throws: AuthError.emptyEmail) {
            try await repository.register(email: " ", password: "password123", displayName: "User")
        }
        await #expect(throws: AuthError.invalidEmail) {
            try await repository.register(email: "invalid-email", password: "password123", displayName: "User")
        }
        await #expect(throws: AuthError.weakPassword) {
            try await repository.register(email: "user@example.com", password: "short", displayName: "User")
        }
        await #expect(throws: AuthError.emptyDisplayName) {
            try await repository.register(email: "user@example.com", password: "password123", displayName: " ")
        }

        let salt = "legacy-salt"
        let legacyHash = SHA256.hash(data: Data((salt + "password123").utf8))
            .map { String(format: "%02x", $0) }
            .joined()
        credentialsStore.store(StoredCredentialsDTO(
            email: "user@example.com",
            passwordHash: legacyHash,
            salt: salt,
            displayName: "Legacy User",
            passwordHashVersion: nil
        ))

        let user = try await repository.login(email: "user@example.com", password: "password123")
        #expect(user.displayName == "Legacy User")
        #expect(credentialsStore.credentials?.passwordHashVersion == 2)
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

    @Test @MainActor
    func expensePresenterFiltersSortsAndCalculatesTotals() {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let food = ExpenseCategory(name: "Food")
        let travel = ExpenseCategory(name: "Travel", isCustom: true)
        let now = Date()
        let lunch = Expense(
            title: "Lunch",
            date: now.addingTimeInterval(-60),
            amount: 120,
            category: food,
            location: "Office",
            notes: "Team"
        )
        let taxi = Expense(
            title: "Taxi",
            date: now.addingTimeInterval(-120),
            amount: 300,
            category: travel,
            location: "Airport",
            notes: ""
        )
        let (presenter, interactor) = makeExpensePresenter(user: user, categories: [food, travel])
        presenter.interactor(
            interactor,
            didLoad: [lunch, taxi],
            categories: [food, travel]
        )

        #expect(presenter.totalAmount == 420)
        #expect(presenter.monthlyAmount == 420)
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch", "Taxi"])

        presenter.searchText = "airport"
        #expect(presenter.visibleExpenses.map(\.title) == ["Taxi"])
        presenter.searchText = "team"
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch"])
        presenter.searchText = "office"
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch"])

        presenter.searchText = ""
        presenter.selectedCategoryID = food.id
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch"])

        presenter.selectedCategoryID = nil
        presenter.sortOption = .amountHighest
        #expect(presenter.visibleExpenses.map(\.title) == ["Taxi", "Lunch"])
        presenter.sortOption = .amountLowest
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch", "Taxi"])
        presenter.sortOption = .dateOldest
        #expect(presenter.visibleExpenses.map(\.title) == ["Taxi", "Lunch"])
        presenter.sortOption = .title
        #expect(presenter.visibleExpenses.map(\.title) == ["Lunch", "Taxi"])
        presenter.dateFilter = .today
        #expect(presenter.visibleExpenses.count == 2)
        #expect(!presenter.isEmpty)
    }

    @Test @MainActor
    func expensePresenterValidatesDraftAndHandlesPresentationState() async throws {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let category = ExpenseCategory(name: "Food")
        let (presenter, interactor) = makeExpensePresenter(user: user, categories: [category])
        presenter.interactor(
            interactor,
            didLoad: [],
            categories: [category]
        )

        presenter.beginCreatingExpense()
        #expect(presenter.isPresentingForm)
        #expect(presenter.draftCategoryID == category.id)

        presenter.saveDraft()
        #expect(presenter.errorMessage != nil)

        presenter.draftTitle = "Lunch"
        presenter.draftAmountText = "not-a-number"
        presenter.saveDraft()
        #expect(presenter.errorMessage != nil)

        presenter.draftAmountText = "125.000"
        presenter.saveDraft()
        try await Task.sleep(for: .milliseconds(100))
        #expect(!presenter.isPresentingForm)
        #expect(presenter.expenses.count == 1)
        #expect(presenter.expenses.first?.amount == 125_000)
        #expect(presenter.toast?.kind == .success)

        presenter.clearToast()
        #expect(presenter.toast == nil)
        presenter.showToast(message: "Something went wrong")
        #expect(presenter.toast?.kind == .danger)
        presenter.clearToast()
    }

    @Test @MainActor
    func expensePresenterRoutesFailureToFormOrToast() {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let (presenter, interactor) = makeExpensePresenter(user: user, categories: [])
        let error = ExpenseValidationError.invalidAmount

        presenter.interactorDidStartLoading()
        presenter.interactor(interactor, didFail: error)
        if case .failed = presenter.state {
            #expect(true)
        } else {
            Issue.record("Expected loading failure state")
        }

        presenter.beginCreatingExpense()
        presenter.interactor(interactor, didFail: error)
        #expect(presenter.errorMessage != nil)

        presenter.isPresentingForm = false
        presenter.interactor(interactor, didFail: error)
        #expect(presenter.toast?.kind == .danger)
    }

    @Test @MainActor
    func expensePresenterEditsCategoriesAndRoutesLogout() async throws {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let builtIn = ExpenseCategory(name: "Food")
        let (presenter, interactor) = makeExpensePresenter(user: user, categories: [builtIn])
        presenter.interactor(interactor, didLoad: [], categories: [builtIn])

        try await presenter.saveCategory(named: "  Travel  ", editing: nil)
        let custom = try #require(presenter.categories.first(where: { $0.name == "Travel" }))
        #expect(custom.name == "Travel")
        #expect(presenter.categories.contains(custom))

        try await presenter.saveCategory(named: "Trips", editing: custom)
        let renamed = try #require(presenter.categories.first(where: { $0.id == custom.id }))
        #expect(renamed.id == custom.id)
        #expect(presenter.categories.contains(renamed))

        await #expect(throws: CategoryValidationError.duplicateName) {
            try await presenter.saveCategory(named: "Food", editing: nil)
        }

        presenter.selectedCategoryID = renamed.id
        try await presenter.deleteCategory(renamed)
        #expect(!presenter.categories.contains(where: { $0.id == renamed.id }))
        #expect(presenter.selectedCategoryID == nil)

        let router = presenter.router
        var didLogout = false
        router.onRoute = { route in
            if case .loggedOut = route { didLogout = true }
        }
        presenter.logout()
        #expect(didLogout)

        presenter.beginEditing(Expense(
            title: "Existing",
            date: Date(),
            amount: 1_250_000,
            category: builtIn,
            location: "Home",
            notes: "Note"
        ))
        #expect(presenter.editingExpense?.title == "Existing")
        #expect(presenter.draftAmountText == "1.250.000")
        #expect(presenter.draftLocation == "Home")
        #expect(presenter.draftNotes == "Note")
    }

    @Test @MainActor
    func expenseInteractorLoadsSavesAndDeletesThroughOutput() async throws {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let category = ExpenseCategory(name: "Food")
        let expenses = StubExpenseRepository()
        let categories = StubCategoryRepository(categories: [category])
        let interactor = makeExpenseInteractor(
            user: user,
            expenseRepository: expenses,
            categoryRepository: categories
        )
        let output = ExpenseOutputSpy()
        interactor.output = output

        interactor.load()
        try await Task.sleep(for: .milliseconds(100))
        #expect(output.didStartLoading)
        #expect(output.loadedCategories == [category])

        let draft = ExpenseDraft(
            title: "Lunch",
            date: Date(),
            amount: 50,
            category: category,
            location: "Office",
            notes: ""
        )
        interactor.save(draft)
        try await Task.sleep(for: .milliseconds(100))
        let saved = try #require(output.savedExpense)
        #expect(saved.title == "Lunch")

        interactor.delete(id: saved.id)
        try await Task.sleep(for: .milliseconds(100))
        #expect(output.deletedExpenseID == saved.id)
    }

    @Test @MainActor
    func authPresenterTogglesResetsAndRoutesAuthentication() {
        let user = AppUser(email: "test@example.com", displayName: "Test User")
        let interactor = AuthInteractor(
            registerUser: StubRegisterUseCase(),
            loginUser: StubLoginUseCase()
        )
        let router = AuthRouter()
        var route: AuthRoute?
        router.onRoute = { route = $0 }
        let presenter = AuthPresenter(interactor: interactor, router: router)

        presenter.toggleMode()
        #expect(presenter.mode == .register)
        presenter.interactorDidStartLoading()
        #expect(presenter.isLoading)
        presenter.interactor(interactor, didFail: AuthError.invalidCredentials)
        #expect(presenter.errorMessage != nil)
        presenter.interactor(interactor, didAuthenticate: user)
        if case let .authenticated(received) = route {
            #expect(received == user)
        } else {
            Issue.record("Expected authenticated route")
        }

        presenter.email = "user@example.com"
        presenter.password = "password123"
        presenter.displayName = "User"
        presenter.reset()
        #expect(presenter.mode == .login)
        #expect(presenter.email.isEmpty)
        #expect(presenter.password.isEmpty)
        #expect(presenter.displayName.isEmpty)
    }

    @Test @MainActor
    func authInteractorReportsRegisterSuccessAndLoginFailure() async throws {
        let output = AuthOutputSpy()
        let interactor = AuthInteractor(
            registerUser: StubRegisterUseCase(),
            loginUser: StubLoginUseCase(shouldFail: true)
        )
        interactor.output = output

        interactor.submit(mode: .register, email: "user@example.com", password: "password123", displayName: "User")
        try await Task.sleep(for: .milliseconds(100))
        #expect(output.authenticatedUser?.email == "user@example.com")
        #expect(output.didStartLoading)

        interactor.submit(mode: .login, email: "user@example.com", password: "password123", displayName: "")
        try await Task.sleep(for: .milliseconds(100))
        #expect(output.error is AuthError)
    }
}

@MainActor
private func makeExpenseInteractor(
    user: AppUser,
    expenseRepository: StubExpenseRepository,
    categoryRepository: StubCategoryRepository
) -> ExpenseInteractor {
    ExpenseInteractor(
        user: user,
        fetchExpenses: DefaultFetchExpensesUseCase(repository: expenseRepository),
        saveExpense: DefaultSaveExpenseUseCase(repository: expenseRepository),
        deleteExpense: DefaultDeleteExpenseUseCase(repository: expenseRepository),
        fetchCategories: DefaultFetchCategoriesUseCase(repository: categoryRepository),
        createCategory: DefaultCreateCategoryUseCase(repository: categoryRepository),
        renameCategory: DefaultRenameCategoryUseCase(repository: categoryRepository),
        deleteCategory: DefaultDeleteCategoryUseCase(
            repository: categoryRepository,
            expenseRepository: expenseRepository
        ),
        operations: ExpenseOperationQueue()
    )
}

@MainActor
private func makeExpensePresenter(
    user: AppUser,
    categories: [ExpenseCategory]
) -> (ExpensePresenter, ExpenseInteractor) {
    let categoryRepository = StubCategoryRepository(categories: categories)
    let expenseRepository = StubExpenseRepository()
    let interactor = makeExpenseInteractor(
        user: user,
        expenseRepository: expenseRepository,
        categoryRepository: categoryRepository
    )
    return (ExpensePresenter(user: user, interactor: interactor, router: ExpenseRouter()), interactor)
}

@MainActor
private final class ExpenseOutputSpy: ExpenseInteractorOutput {
    var didStartLoading = false
    var loadedCategories: [ExpenseCategory] = []
    var savedExpense: Expense?
    var deletedExpenseID: UUID?
    var failure: Error?

    func interactorDidStartLoading() {
        didStartLoading = true
    }

    func interactor(_ interactor: ExpenseInteractor, didLoad expenses: [Expense], categories: [ExpenseCategory]) {
        loadedCategories = categories
    }

    func interactor(_ interactor: ExpenseInteractor, didSave expense: Expense) {
        savedExpense = expense
    }

    func interactor(_ interactor: ExpenseInteractor, didDeleteExpenseWithID id: UUID) {
        deletedExpenseID = id
    }

    func interactor(_ interactor: ExpenseInteractor, didFail error: Error) {
        failure = error
    }
}

@MainActor
private final class AuthOutputSpy: AuthInteractorOutput {
    var didStartLoading = false
    var authenticatedUser: AppUser?
    var error: Error?

    func interactorDidStartLoading() {
        didStartLoading = true
    }

    func interactor(_ interactor: AuthInteractor, didAuthenticate user: AppUser) {
        authenticatedUser = user
    }

    func interactor(_ interactor: AuthInteractor, didFail error: Error) {
        self.error = error
    }
}

private struct StubRegisterUseCase: RegisterUserUseCase {
    func execute(email: String, password: String, displayName: String) async throws -> AppUser {
        AppUser(email: email.lowercased(), displayName: displayName)
    }
}

private struct StubLoginUseCase: LoginUserUseCase {
    let shouldFail: Bool

    init(shouldFail: Bool = false) {
        self.shouldFail = shouldFail
    }

    func execute(email: String, password: String) async throws -> AppUser {
        if shouldFail {
            throw AuthError.invalidCredentials
        }
        return AppUser(email: email.lowercased(), displayName: "User")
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
    private let lock = NSLock()
    private var storedCredentials: StoredCredentialsDTO?

    var credentials: StoredCredentialsDTO? {
        lock.lock()
        defer { lock.unlock() }
        return storedCredentials
    }

    func store(_ credentials: StoredCredentialsDTO) {
        lock.lock()
        defer { lock.unlock() }
        storedCredentials = credentials
    }

    func load() throws -> StoredCredentialsDTO? {
        self.credentials
    }

    func save(_ credentials: StoredCredentialsDTO) throws {
        store(credentials)
    }
}
