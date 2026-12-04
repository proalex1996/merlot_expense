import Domain

public enum ExpenseMapper {
    public static func toEntity(_ dto: ExpenseDTO) -> Expense {
        Expense(id: dto.id, title: dto.title, date: dto.date, amount: dto.amount,
                category: CategoryMapper.toEntity(dto.category), location: dto.location, notes: dto.notes)
    }

    public static func toDTO(_ entity: Expense) -> ExpenseDTO {
        ExpenseDTO(id: entity.id, title: entity.title, date: entity.date, amount: entity.amount,
                   category: CategoryMapper.toDTO(entity.category), location: entity.location, notes: entity.notes)
    }
}
