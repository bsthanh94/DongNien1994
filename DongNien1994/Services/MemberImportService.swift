import Foundation
import CoreXLSX

enum MemberImportService {

    /// Đọc file .xlsx — sheet đầu tiên.
    /// Cột A = Họ tên, B = SĐT, C = Ghi chú. Bỏ qua dòng 1 (header).
    static func importMembers(from url: URL) throws -> [(name: String, phone: String, note: String)] {
        guard let file = XLSXFile(filepath: url.path) else {
            throw NSError(domain: "Import", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "Không mở được file Excel"])
        }

        // ✅ FIX: parseSharedStrings() trả về optional — dùng try? và giữ kiểu SharedStrings?
        let sharedStrings: SharedStrings? = try? file.parseSharedStrings()

        let paths = try file.parseWorksheetPaths()
        guard let firstPath = paths.first else { return [] }
        let worksheet = try file.parseWorksheet(at: firstPath)
        let rows = worksheet.data?.rows ?? []

        var results: [(String, String, String)] = []
        for (idx, row) in rows.enumerated() {
            if idx == 0 { continue } // bỏ header

            var name = ""
            var phone = ""
            var note = ""

            for cell in row.cells {
                let col = cell.reference.column.value
                // ✅ stringValue nhận SharedStrings? — truyền thẳng sharedStrings
                let s = cell.stringValue(sharedStrings) ?? ""
                switch col {
                case "A": name = s
                case "B": phone = s
                case "C": note = s
                default: break
                }
            }

            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                results.append((trimmed, phone, note))
            }
        }
        return results
    }
}
