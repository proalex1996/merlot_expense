//
//  CategoryRepositoryImpl.swift
//  merlot_tracking_app
//

import Foundation
import Domain

public actor CategoryRepositoryImpl: CategoryRepository {
    private let dataSource: CategoryLocalDataSource

    public init(dataSource: CategoryLocalDataSource = UserDefaultsCategoryDataSource()) {
        self.dataSource = dataSource
    }

    public func fetch(for user: AppUser) async throws -> [ExpenseCategory] {
        try await dataSource.fetch(for: user).map(CategoryMapper.toEntity)
    }

    public func create(_ category: ExpenseCategory, for user: AppUser) async throws {
        let name = try ExpenseCategory.validatedName(category.name)
        let dto = CategoryMapper.toDTO(
            ExpenseCategory(id: category.id, name: name, isCustom: category.isCustom)
        )

        try await dataSource.update(for: user) { categories in
            guard !categories.contains(where: { CategoryMapper.toEntity($0).hasName(name) }) else {
                throw CategoryValidationError.duplicateName
            }
            categories.append(dto)
        }
    }

    public func rename(id: UUID, name: String, for user: AppUser) async throws -> ExpenseCategory {
        let name = try ExpenseCategory.validatedName(name)

        return try await dataSource.update(for: user) { categories in
            guard let index = categories.firstIndex(where: { $0.id == id }) else {
                throw CategoryValidationError.notFound
            }
            let category = categories[index]
            guard category.isCustom else { throw CategoryValidationError.protectedCategory }
            guard !categories.contains(where: {
                $0.id != id && CategoryMapper.toEntity($0).hasName(name)
            }) else {
                throw CategoryValidationError.duplicateName
            }

            let renamedCategory = ExpenseCategory(id: id, name: name, isCustom: category.isCustom)
            categories[index] = CategoryMapper.toDTO(renamedCategory)
            return renamedCategory
        }
    }

    public func delete(id: UUID, for user: AppUser) async throws {
        try await dataSource.update(for: user) { categories in
            guard let index = categories.firstIndex(where: { $0.id == id }) else {
                throw CategoryValidationError.notFound
            }
            guard categories[index].isCustom else { throw CategoryValidationError.protectedCategory }
            categories.remove(at: index)
        }
    }
}
