import Domain

public protocol ExpenseLocalDataSource: Sendable {
    func fetch(for user: AppUser) async throws -> [ExpenseDTO]
    func save(_ expenses: [ExpenseDTO], for user: AppUser) async throws
}
