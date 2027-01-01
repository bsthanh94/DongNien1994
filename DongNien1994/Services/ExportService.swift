import Foundation

enum ExportService {

    enum Cell {
        case text(String)
        case number(Int)
    }

    static func exportXLSX(
        members: [Member],
        expenses: [Expense],
        receipts: [Receipt]
    ) throws -> URL {

        let sheet1 = buildSummarySheet(members: members, expenses: expenses, receipts: receipts)
        let sheet2 = buildExpensesSheet(expenses: expenses)
        let sheet3 = buildReceiptsSheet(receipts: receipts)
        let sheet4 = buildPerMemberSheet(members: members, expenses: expenses, receipts: receipts)

        let sheets: [(String, String)] = [
            ("Tổng hợp", sheet1),
            ("Chi tiết chi", sheet2),
            ("Chi tiết thu", sheet3),
            ("Theo người", sheet4)
        ]

        var entries: [ZIPWriter.Entry] = []
        entries.append(.init(name: "[Content_Types].xml", data: Data(contentTypes(count: sheets.count).utf8)))
        entries.append(.init(name: "_rels/.rels", data: Data(rootRels().utf8)))
        entries.append(.init(name: "xl/workbook.xml", data: Data(workbook(sheets: sheets.map { $0.0 }).utf8)))
        entries.append(.init(name: "xl/_rels/workbook.xml.rels", data: Data(workbookRels(count: sheets.count).utf8)))
        entries.append(.init(name: "xl/styles.xml", data: Data(styles().utf8)))

        for (i, sheet) in sheets.enumerated() {
            entries.append(.init(name: "xl/worksheets/sheet\(i + 1).xml",
                                 data: Data(sheet.1.utf8)))
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("dongnien94_\(Formatters.dayStamp()).xlsx")
        try? FileManager.default.removeItem(at: url)
        try ZIPWriter.write(entries: entries, to: url)
        return url
    }

    // MARK: - Sheets

    private static func buildSummarySheet(members: [Member], expenses: [Expense], receipts: [Receipt]) -> String {
        var rows: [[Cell]] = []
        rows.append([.text("Tổng quan")])
        rows.append([.text("Tổng chi"), .number(DataService.totalExpense(expenses))])
        rows.append([.text("Tổng thu"), .number(DataService.totalReceipts(receipts))])
        rows.append([.text("Còn phải thu"), .number(DataService.totalOutstanding(members: members))])
        rows.append([])
        rows.append([.text("Thành viên"), .text("Tổng phải chia"), .text("Tổng đã nộp"), .text("Còn nợ")])
        let sorted = members.sorted { $0.name < $1.name }
        for m in sorted {
            rows.append([
                .text(m.name + (m.isLeader ? " (Trưởng nhóm)" : "")),
                .number(DataService.totalShared(for: m)),
                .number(DataService.totalPaid(for: m)),
                .number(DataService.debt(for: m))
            ])
        }
        return buildSheetXML(rows: rows)
    }

    private static func buildExpensesSheet(expenses: [Expense]) -> String {
        var rows: [[Cell]] = []
        rows.append([
            .text("Ngày"), .text("Mô tả"), .text("Danh mục"), .text("Tổng tiền"),
            .text("Số người"), .text("Mỗi người"), .text("Dư"),
            .text("Người tham gia")
        ])
        for e in expenses.sorted(by: { $0.date < $1.date }) {
            let count = e.shares.count
            let (per, rem) = DataService.splitEvenly(total: e.amount, count: count)
            let names = e.shares.compactMap { $0.member?.name }.joined(separator: ", ")
            rows.append([
                .text(Formatters.date(e.date)),
                .text(e.memo),
                .text(e.categoryName),
                .number(e.amount),
                .number(count),
                .number(per),
                .number(rem),
                .text(names)
            ])
        }
        return buildSheetXML(rows: rows)
    }

    private static func buildReceiptsSheet(receipts: [Receipt]) -> String {
        var rows: [[Cell]] = []
        rows.append([.text("Ngày"), .text("Thành viên"), .text("Số tiền"), .text("Ghi chú")])
        for r in receipts.sorted(by: { $0.date < $1.date }) {
            rows.append([
                .text(Formatters.date(r.date)),
                .text(r.member?.name ?? "?"),
                .number(r.amount),
                .text(r.note)
            ])
        }
        return buildSheetXML(rows: rows)
    }

    private static func buildPerMemberSheet(members: [Member], expenses: [Expense], receipts: [Receipt]) -> String {
        var rows: [[Cell]] = []
        rows.append([.text("Thành viên"), .text("Loại"), .text("Ngày"), .text("Nội dung"), .text("Số tiền")])
        for m in members.sorted(by: { $0.name < $1.name }) {
            for s in m.shares {
                rows.append([
                    .text(m.name),
                    .text("Phải chia"),
                    .text(Formatters.date(s.expense?.date ?? Date())),
                    .text(s.expense?.memo ?? ""),
                    .number(s.amount)
                ])
            }
            for r in m.receipts {
                rows.append([
                    .text(m.name),
                    .text("Đã nộp"),
                    .text(Formatters.date(r.date)),
                    .text(r.note),
                    .number(r.amount)
                ])
            }
        }
        return buildSheetXML(rows: rows)
    }

    // MARK: - XLSX XML builders

    private static func buildSheetXML(rows: [[Cell]]) -> String {
        var xml = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#
        xml += #"<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>"#
        for (rIdx, row) in rows.enumerated() {
            let rowNum = rIdx + 1
            xml += "<row r=\"\(rowNum)\">"
            for (cIdx, cell) in row.enumerated() {
                let ref = columnLetter(cIdx) + "\(rowNum)"
                switch cell {
                case .text(let s):
                    xml += "<c r=\"\(ref)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(escapeXML(s))</t></is></c>"
                case .number(let n):
                    xml += "<c r=\"\(ref)\"><v>\(n)</v></c>"
                }
            }
            xml += "</row>"
        }
        xml += "</sheetData></worksheet>"
        return xml
    }

    private static func columnLetter(_ index: Int) -> String {
        var n = index + 1
        var result = ""
        while n > 0 {
            let rem = (n - 1) % 26
            result = String(UnicodeScalar(65 + rem)!) + result
            n = (n - 1) / 26
        }
        return result
    }

    private static func escapeXML(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
         .replacingOccurrences(of: "\"", with: "&quot;")
         .replacingOccurrences(of: "'", with: "&apos;")
    }

    private static func contentTypes(count: Int) -> String {
        var xml = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#
        xml += #"<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">"#
        xml += #"<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>"#
        xml += #"<Default Extension="xml" ContentType="application/xml"/>"#
        xml += #"<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>"#
        for i in 1...count {
            xml += #"<Override PartName="/xl/worksheets/sheet\#(i).xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>"#
        }
        xml += #"<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>"#
        xml += "</Types>"
        return xml
    }

    private static func rootRels() -> String {
        #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"# +
        #"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">"# +
        #"<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>"# +
        "</Relationships>"
    }

    private static func workbook(sheets: [String]) -> String {
        var xml = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#
        xml += #"<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>"#
        for (i, name) in sheets.enumerated() {
            xml += #"<sheet name="\#(escapeXML(name))" sheetId="\#(i + 1)" r:id="rId\#(i + 1)"/>"#
        }
        xml += "</sheets></workbook>"
        return xml
    }

    private static func workbookRels(count: Int) -> String {
        var xml = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#
        xml += #"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">"#
        for i in 1...count {
            xml += #"<Relationship Id="rId\#(i)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet\#(i).xml"/>"#
        }
        let stylesRId = count + 1
        xml += #"<Relationship Id="rId\#(stylesRId)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>"#
        xml += "</Relationships>"
        return xml
    }

    private static func styles() -> String {
        #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"# +
        #"<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">"# +
        #"<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>"# +
        #"<fills count="1"><fill><patternFill patternType="none"/></fill></fills>"# +
        #"<borders count="1"><border/></borders>"# +
        #"<cellStyleXfs count="1"><xf/></cellStyleXfs>"# +
        #"<cellXfs count="1"><xf xfId="0"/></cellXfs>"# +
        "</styleSheet>"
    }
}
