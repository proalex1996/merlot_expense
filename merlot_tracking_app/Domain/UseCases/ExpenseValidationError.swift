public enum ExpenseValidationError: Error, Equatable {
    case emptyTitle
    case titleTooLong
    case invalidAmount
    case dateInFuture
    case missingCategory
    case locationTooLong
    case notesTooLong
}
