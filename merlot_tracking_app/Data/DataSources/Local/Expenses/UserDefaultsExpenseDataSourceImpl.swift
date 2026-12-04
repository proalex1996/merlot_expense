import Domain
import Foundation

public actor UserDefaultsExpenseDataSource: ExpenseLocalDataSource {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func fetch(for user: AppUser) async throws -> [ExpenseDTO] {
        guard let data = defaults.data(forKey: "expenses.\(user.email)"), !data.isEmpty else { return [] }
        do {
            return try JSONDecoder().decode([ExpenseDTO].self, from: data)
        } catch {
            throw PersistenceError.readFailed
        }
    }

    public func save(_ expenses: [ExpenseDTO], for user: AppUser) async throws {
        do {
            defaults.set(try JSONEncoder().encode(expenses), forKey: "expenses.\(user.email)")
        } catch {
            throw PersistenceError.writeFailed
        }
    }
}
