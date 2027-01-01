import Foundation
import SwiftData

@Model
final class ExpenseShare {
    var id: UUID
    var amount: Int
    var member: Member?
    var expense: Expense?

    init(member: Member, amount: Int) {
        self.id = UUID()
        self.amount = amount
        self.member = member
    }
}
