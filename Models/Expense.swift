import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID
    var date: Date
    var amount: Int
    var memo: String
    var categoryID: UUID?
    var categoryName: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ExpenseShare.expense)
    var shares: [ExpenseShare] = []

    init(date: Date, amount: Int, memo: String, category: ExpenseCategory?) {
        self.id = UUID()
        self.date = date
        self.amount = amount
        self.memo = memo
        self.categoryID = category?.id
        self.categoryName = category?.name ?? "Khác"
        self.createdAt = Date()
    }
}
