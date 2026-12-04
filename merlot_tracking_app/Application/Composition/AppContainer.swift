//
//  AppContainer.swift
//  merlot_tracking_app
//
//  Composition root. Application owns assembly so Core stays infrastructure-only.
//

import Data
import Domain
import Foundation

@MainActor
final class AppContainer {
    let authRepository: AuthRepository

    private let expenseRepository: ExpenseRepository
    private let categoryRepository: CategoryRepository
    private let expenseOperations = ExpenseOperationQueue()

    init() {
        authRepository = AuthRepositoryImpl()
        expenseRepository = ExpenseRepositoryImpl()
        categoryRepository = CategoryRepositoryImpl()
    }

    func prepareForLaunch() async {
        if ProcessInfo.processInfo.arguments.contains("--ui-test-logout") {
            try? await authRepository.logout()
        }
    }

    func makeAuthPresenter() -> AuthPresenter {
        let interactor = AuthInteractor(
            registerUser: DefaultRegisterUserUseCase(repository: authRepository),
            loginUser: DefaultLoginUserUseCase(repository: authRepository)
        )
        return AuthPresenter(interactor: interactor, router: AuthRouter())
    }

    func makeExpensePresenter(for user: AppUser) -> ExpensePresenter {
        let interactor = ExpenseInteractor(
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
            operations: expenseOperations
        )
        return ExpensePresenter(user: user, interactor: interactor, router: ExpenseRouter())
    }
}
