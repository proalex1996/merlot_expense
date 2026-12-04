import Domain
import Foundation

public actor UserDefaultsCategoryDataSource: CategoryLocalDataSource {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func fetch(for user: AppUser) throws -> [ExpenseCategoryDTO] {
        let key = "categories.\(user.email)"
        if let categories = try read(forKey: key) {
            return categories
        }

        let categories = ExpenseCategory.defaults.map(CategoryMapper.toDTO)
        try write(categories, forKey: key)
        return categories
    }

    public func update<Result: Sendable>(
        for user: AppUser,
        _ mutation: @Sendable (inout [ExpenseCategoryDTO]) throws -> Result
    ) throws -> Result {
        let key = "categories.\(user.email)"
        var categories = try read(forKey: key) ?? ExpenseCategory.defaults.map(CategoryMapper.toDTO)
        let result = try mutation(&categories)
        try write(categories, forKey: key)
        return result
    }

    private func read(forKey key: String) throws -> [ExpenseCategoryDTO]? {
        guard let data = defaults.data(forKey: key), !data.isEmpty else { return nil }
        do {
            return try JSONDecoder().decode([ExpenseCategoryDTO].self, from: data)
        } catch {
            throw PersistenceError.readFailed
        }
    }

    private func write(_ categories: [ExpenseCategoryDTO], forKey key: String) throws {
        do {
            defaults.set(try JSONEncoder().encode(categories), forKey: key)
        } catch {
            throw PersistenceError.writeFailed
        }
    }
}
