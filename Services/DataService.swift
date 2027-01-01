import Foundation

enum DataService {

    /// Chia đều, làm tròn xuống. Phần dư (remainder) do người CUỐI chịu.
    /// Trả về (perPerson, remainder).
    static func splitEvenly(total: Int, count: Int) -> (perPerson: Int, remainder: Int) {
        guard count > 0 else { return (0, 0) }
        let per = total / count
        let rem = total - per * count
        return (per, rem)
    }

    static func totalShared(for member: Member) -> Int {
        member.shares.reduce(0) { $0 + $1.amount }
    }

    static func totalPaid(for member: Member) -> Int {
        member.receipts.reduce(0) { $0 + $1.amount }
    }

    /// Dương = thành viên còn nợ leader. Âm = leader nợ lại.
    static func debt(for member: Member) -> Int {
        totalShared(for: member) - totalPaid(for: member)
    }

    static func totalExpense(_ expenses: [Expense]) -> Int {
        expenses.reduce(0) { $0 + $1.amount }
    }

    static func totalReceipts(_ receipts: [Receipt]) -> Int {
        receipts.reduce(0) { $0 + $1.amount }
    }

    /// Tổng còn phải thu (không tính leader).
    static func totalOutstanding(members: [Member]) -> Int {
        members
            .filter { !$0.isLeader }
            .reduce(0) { $0 + max(0, debt(for: $1)) }
    }

    /// Danh sách thành viên có công nợ, sort giảm dần.
    static func debtList(members: [Member]) -> [(Member, Int)] {
        members
            .map { ($0, debt(for: $0)) }
            .sorted { $0.1 > $1.1 }
    }
}
