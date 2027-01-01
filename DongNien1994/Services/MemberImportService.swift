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

        // ✅ FIX: parseSharedStrings() -> SharedStrings? (throws)
        //    Dùng do/catch thay vì try? để giữ đúng kiểu đơn optional.
        let sharedStrings: SharedStrings?
        do {
            sharedStrings = try file.parseSharedStrings()
        } catch {
            sharedStrings = nil
        }

        let paths = try file.parseWorksheetPaths()
        guard let firstPath = paths.first else { return [] }
        let worksheet = try file.parseWorksheet(at: firstPath)
        let rows = worksheet.data?.rows ?? []

        var results: [(String, String, String)] = []
        for (idx, row) in rows.enumerated() {
            if idx == 0 { continue }

            var name = ""
            var phone = ""
            var note = ""

            for cell in row.cells {
                let col = cell.reference.column.value
                let s: String

                // ✅ FIX: unwrap sharedStrings -> truyền SharedStrings (non-optional)
                if let shared = sharedStrings {
                    s = cell.stringValue(shared)           // shared: SharedStrings ✅
                        ?? cell.inlineString?.text          // fallback nếu là inline string
                        ?? cell.value                       // fallback cuối (number/raw)
                        ?? ""
                } else {
                    // File không có sharedStrings.xml — đọc inline string hoặc raw value
                    s = cell.inlineString?.text
                        ?? cell.value
                        ?? ""
                }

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
