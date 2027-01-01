import Foundation
import SwiftData

@Model
final class Receipt {
    var id: UUID
    var date: Date
    var amount: Int
    var note: String
    var member: Member?
    var createdAt: Date

    init(date: Date, amount: Int, note: String, member: Member) {
        self.id = UUID()
        self.date = date
        self.amount = amount
        self.note = note
        self.member = member
        self.createdAt = Date()
    }
}
