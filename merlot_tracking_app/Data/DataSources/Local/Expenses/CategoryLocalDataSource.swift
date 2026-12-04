import Domain

public protocol CategoryLocalDataSource: Sendable {
    func fetch(for user: AppUser) async throws -> [ExpenseCategoryDTO]
    func update<Result: Sendable>(
        for user: AppUser,
        _ mutation: @Sendable (inout [ExpenseCategoryDTO]) throws -> Result
    ) async throws -> Result
}
