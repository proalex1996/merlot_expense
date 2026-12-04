public enum CategoryValidationError: Error, Equatable {
    case emptyName
    case nameTooLong
    case duplicateName
    case notFound
    case protectedCategory
    case inUse
}
