import Foundation
import SwiftData

// MARK: - Backup DTOs
struct BackupFile: Codable {
    let version: Int
    let exportedAt: Date
    let members: [MemberDTO]
    let categories: [CategoryDTO]
    let expenses: [ExpenseDTO]
    let receipts: [ReceiptDTO]
}

struct MemberDTO: Codable {
    let id: UUID
    let name: String
    let phone: String
    let note: String
    let isLeader: Bool
    let createdAt: Date
}

struct CategoryDTO: Codable {
    let id: UUID
    let name: String
    let note: String
}

struct ExpenseDTO: Codable {
    let id: UUID
    let date: Date
    let amount: Int
    let memo: String
    let categoryID: UUID?
    let categoryName: String
    let createdAt: Date
    let shares: [ShareDTO]
}

struct ShareDTO: Codable {
    let id: UUID
    let memberID: UUID
    let amount: Int
}

struct ReceiptDTO: Codable {
    let id: UUID
    let date: Date
    let amount: Int
    let note: String
    let memberID: UUID?
    let createdAt: Date
}

enum BackupService {

    static func makeBackup(
        members: [Member],
        categories: [ExpenseCategory],
        expenses: [Expense],
        receipts: [Receipt]
    ) -> BackupFile {
        let m = members.map {
            MemberDTO(id: $0.id, name: $0.name, phone: $0.phone,
                      note: $0.note, isLeader: $0.isLeader, createdAt: $0.createdAt)
        }
        let c = categories.map {
            CategoryDTO(id: $0.id, name: $0.name, note: $0.note)
        }
        let e = expenses.map { ex in
            ExpenseDTO(
                id: ex.id, date: ex.date, amount: ex.amount, memo: ex.memo,
                categoryID: ex.categoryID, categoryName: ex.categoryName,
                createdAt: ex.createdAt,
                shares: ex.shares.map {
                    ShareDTO(id: $0.id, memberID: $0.member?.id ?? UUID(), amount: $0.amount)
                }
            )
        }
        let r = receipts.map {
            ReceiptDTO(id: $0.id, date: $0.date, amount: $0.amount,
                       note: $0.note, memberID: $0.member?.id, createdAt: $0.createdAt)
        }
        return BackupFile(version: 1, exportedAt: Date(),
                          members: m, categories: c, expenses: e, receipts: r)
    }

    static func writeBackup(_ backup: BackupFile) throws -> URL {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try enc.encode(backup)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("dongnien94_\(Formatters.fileStamp()).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func readBackup(from url: URL) throws -> BackupFile {
        let data = try Data(contentsOf: url)
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try dec.decode(BackupFile.self, from: data)
    }

    /// Ghi đè toàn bộ dữ liệu (cảnh báo trước khi gọi).
    static func restore(_ backup: BackupFile, context: ModelContext) throws {
        try context.delete(model: ExpenseShare.self)
        try context.delete(model: Expense.self)
        try context.delete(model: Receipt.self)
        try context.delete(model: Member.self)
        try context.delete(model: ExpenseCategory.self)
        try context.save()

        var memberByID: [UUID: Member] = [:]
        for d in backup.members {
            let m = Member(name: d.name, phone: d.phone, note: d.note, isLeader: d.isLeader)
            m.id = d.id
            m.createdAt = d.createdAt
            context.insert(m)
            memberByID[d.id] = m
        }
        for d in backup.categories {
            let c = ExpenseCategory(name: d.name, note: d.note)
            c.id = d.id
            context.insert(c)
        }
        for d in backup.expenses {
            let e = Expense(date: d.date, amount: d.amount, memo: d.memo, category: nil)
            e.id = d.id
            e.categoryID = d.categoryID
            e.categoryName = d.categoryName
            e.createdAt = d.createdAt
            context.insert(e)
            for s in d.shares {
                guard let m = memberByID[s.memberID] else { continue }
                let sh = ExpenseShare(member: m, amount: s.amount)
                sh.id = s.id
                sh.expense = e
                context.insert(sh)
                e.shares.append(sh)
            }
        }
        for d in backup.receipts {
            guard let m = d.memberID.flatMap({ memberByID[$0] }) else { continue }
            let r = Receipt(date: d.date, amount: d.amount, note: d.note, member: m)
            r.id = d.id
            r.createdAt = d.createdAt
            context.insert(r)
            m.receipts.append(r)
        }
        try context.save()
    }
}
