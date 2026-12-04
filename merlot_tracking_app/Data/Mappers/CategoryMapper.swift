import Domain

public enum CategoryMapper {
    public static func toEntity(_ dto: ExpenseCategoryDTO) -> ExpenseCategory {
        ExpenseCategory(id: dto.id, name: dto.name, isCustom: dto.isCustom)
    }

    public static func toDTO(_ entity: ExpenseCategory) -> ExpenseCategoryDTO {
        ExpenseCategoryDTO(id: entity.id, name: entity.name, isCustom: entity.isCustom)
    }
}
