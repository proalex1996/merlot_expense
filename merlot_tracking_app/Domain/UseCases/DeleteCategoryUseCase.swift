import Foundation

public protocol DeleteCategoryUseCase: Sendable {
    func execute(id: UUID, for user: AppUser) async throws
}
