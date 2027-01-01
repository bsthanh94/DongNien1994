import Foundation
import SwiftData

@Model
final class Member {
    var id: UUID
    var name: String
    var phone: String
    var note: String
    var isLeader: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ExpenseShare.member)
    var shares: [ExpenseShare] = []

    @Relationship(deleteRule: .cascade, inverse: \Receipt.member)
    var receipts: [Receipt] = []

    init(name: String, phone: String = "", note: String = "", isLeader: Bool = false) {
        self.id = UUID()
        self.name = name
        self.phone = phone
        self.note = note
        self.isLeader = isLeader
        self.createdAt = Date()
    }
}
