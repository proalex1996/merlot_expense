//
//  ExpenseInteractor.swift
//  merlot_tracking_app
//

import Foundation
import Domain

@MainActor
final class ExpenseInteractor {
    weak var output: ExpenseInteractorOutput?

    private let user: AppUser
    private let fetchExpenses: FetchExpensesUseCase
    private let saveExpense: SaveExpenseUseCase
    private let deleteExpense: DeleteExpenseUseCase
    private let fetchCategories: FetchCategoriesUseCase
    private let createCategory: CreateCategoryUseCase
    private let renameCategory: RenameCategoryUseCase
    private let deleteCategory: DeleteCategoryUseCase
    private let operations: ExpenseOperationQueue
    private var loadTask: Task<Void, Error>?

    init(
        user: AppUser,
        fetchExpenses: FetchExpensesUseCase,
        saveExpense: SaveExpenseUseCase,
        deleteExpense: DeleteExpenseUseCase,
        fetchCategories: FetchCategoriesUseCase,
        createCategory: CreateCategoryUseCase,
        renameCategory: RenameCategoryUseCase,
        deleteCategory: DeleteCategoryUseCase,
        operations: ExpenseOperationQueue
    ) {
        self.user = user
        self.fetchExpenses = fetchExpenses
        self.saveExpense = saveExpense
        self.deleteExpense = deleteExpense
        self.fetchCategories = fetchCategories
        self.createCategory = createCategory
        self.renameCategory = renameCategory
        self.deleteCategory = deleteCategory
        self.operations = operations
    }

    func load() {
        loadTask?.cancel()
        loadTask = operations.enqueue { [weak self] in
            guard let self else { return }
            output?.interactorDidStartLoading()
            do {
                async let expenses = fetchExpenses.execute(for: user)
                async let categories = fetchCategories.execute(for: user)
                let (loadedExpenses, loadedCategories) = try await (expenses, categories)
                guard !Task.isCancelled else { return }
                output?.interactor(self, didLoad: loadedExpenses, categories: loadedCategories)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                output?.interactor(self, didFail: error)
            }
        }
    }

    func save(_ draft: ExpenseDraft) {
        let fetchCategories = fetchCategories
        let saveExpense = saveExpense
        let user = user
        run {
            if let category = draft.category {
                let categories = try await fetchCategories.execute(for: user)
                guard categories.contains(where: { $0.id == category.id }) else {
                    throw ExpenseValidationError.missingCategory
                }
            }
            return try await saveExpense.execute(draft, for: user)
        } onSuccess: { [weak self] expense in
            guard let self else { return }
            output?.interactor(self, didSave: expense)
        }
    }

    func delete(id: UUID) {
        let deleteExpense = deleteExpense
        let user = user
        run { [deleteExpense, user] in try await deleteExpense.execute(id: id, for: user) } onSuccess: { [weak self] _ in
            guard let self else { return }
            output?.interactor(self, didDeleteExpenseWithID: id)
        }
    }

    func createCategory(named name: String) async throws -> ExpenseCategory {
        try await operations.enqueue { [createCategory, user] in
            try await createCategory.execute(name: name, for: user)
        }.value
    }

    func renameCategory(id: UUID, to name: String) async throws -> ExpenseCategory {
        try await operations.enqueue { [renameCategory, user] in
            try await renameCategory.execute(id: id, name: name, for: user)
        }.value
    }

    func deleteCategory(id: UUID) async throws {
        try await operations.enqueue { [deleteCategory, user] in
            try await deleteCategory.execute(id: id, for: user)
        }.value
    }

    private func run<Success: Sendable>(
        _ operation: @escaping @Sendable () async throws -> Success,
        onSuccess: @escaping @MainActor (Success) -> Void
    ) {
        _ = operations.enqueue { [weak self] in
            guard let self else { return }
            do {
                let result = try await operation()
                guard !Task.isCancelled else { return }
                onSuccess(result)
            } catch is CancellationError {
                return
            } catch {
                output?.interactor(self, didFail: error)
            }
        }
    }
}

@MainActor
final class ExpenseOperationQueue {
    private var pending: Task<Void, Never>?

    func enqueue<Result: Sendable>(
        _ operation: @escaping @MainActor () async throws -> Result
    ) -> Task<Result, Error> {
        let previous = pending
        let task = Task {
            await previous?.value
            try Task.checkCancellation()
            return try await operation()
        }
        pending = Task { _ = await task.result }
        return task
    }
}
