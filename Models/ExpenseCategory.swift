import Foundation
import SwiftData

@Model
final class ExpenseCategory {
    var id: UUID
    var name: String
    var note: String

    init(name: String, note: String = "") {
        self.id = UUID()
        self.name = name
        self.note = note
    }
}
