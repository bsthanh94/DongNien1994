import SwiftUI
import SwiftData

struct ReportsView: View {
    @Query private var members: [Member]
    @Query private var expenses: [Expense]
    @Query private var receipts: [Receipt]

    enum Mode: String, CaseIterable {
        case day = "Theo ngày"
        case member = "Theo người"
        case all = "Toàn thời gian"
    }

    @State private var mode: Mode = .all
    @State private var selectedDate = Date()
    @State private var selectedMember: Member?
    @State private var exportURL: URL?
    @State private var showShare = false
    @State private var errorMsg: String?

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Chế độ xem", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                switch mode {
                case .day: dayReport
                case .member: memberReport
                case .all: allReport
                }
            }
            .navigationTitle("Báo cáo")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        exportExcel()
                    } label: { Label("Xuất Excel", systemImage: "square.and.arrow.up") }
                }
            }
            .sheet(isPresented: $showShare) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
            .alert("Lỗi", isPresented: Binding(get: { errorMsg != nil }, set: { _ in errorMsg = nil })) {
                Button("OK", role: .cancel) { }
            } message: { Text(errorMsg ?? "") }
        }
    }

    // MARK: - Reports

    private var dayReport: some View {
        let dayStart = Calendar.current.startOfDay(for: selectedDate)
        let dayExpenses = expenses.filter {
            Calendar.current.isDate($0.date, inSameDayAs: dayStart)
        }
        let dayReceipts = receipts.filter {
            Calendar.current.isDate($0.date, inSameDayAs: dayStart)
        }

        return List {
            Section {
                DatePicker("Chọn ngày", selection: $selectedDate, displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "vi_VN"))
            }

            Section("Tổng quan ngày") {
                LabeledContent("Tổng chi",
                               value: Formatters.currency(DataService.totalExpense(dayExpenses)))
                LabeledContent("Tổng thu",
                               value: Formatters.currency(DataService.totalReceipts(dayReceipts)))
            }

            Section("Khoản chi (\(dayExpenses.count))") {
                ForEach(dayExpenses) { e in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(e.memo)
                            Text(e.categoryName).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(Formatters.currency(e.amount)).foregroundColor(.red)
                    }
                }
            }

            Section("Khoản thu (\(dayReceipts.count))") {
                ForEach(dayReceipts) { r in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(r.member?.name ?? "?")
                            if !r.note.isEmpty {
                                Text(r.note).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        Text(Formatters.currency(r.amount)).foregroundColor(.green)
                    }
                }
            }
        }
    }

    private var memberReport: some View {
        VStack {
            Picker("Chọn thành viên", selection: $selectedMember) {
                Text("Chọn...").tag(Optional<Member>.none)
                ForEach(members) { m in
                    Text(m.name).tag(Optional(m))
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal)

            if let m = selectedMember {
                List {
                    Section("Tổng quan") {
                        LabeledContent("Phải chia",
                                       value: Formatters.currency(DataService.totalShared(for: m)))
                        LabeledContent("Đã nộp",
                                       value: Formatters.currency(DataService.totalPaid(for: m)))
                        let d = DataService.debt(for: m)
                        LabeledContent("Còn nợ") {
                            Text(Formatters.currency(d))
                                .foregroundColor(d > 0 ? .red : .green).bold()
                        }
                    }
                    Section("Chi tiết chia (\(m.shares.count))") {
                        ForEach(m.shares) { s in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(s.expense?.memo ?? "?")
                                    Text(Formatters.date(s.expense?.date ?? Date()))
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(Formatters.currency(s.amount)).foregroundColor(.red)
                            }
                        }
                    }
                    Section("Chi tiết thu (\(m.receipts.count))") {
                        ForEach(m.receipts) { r in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(r.note.isEmpty ? "(Không ghi chú)" : r.note)
                                    Text(Formatters.date(r.date))
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(Formatters.currency(r.amount)).foregroundColor(.green)
                            }
                        }
                    }
                }
            } else {
                Text("Chọn một thành viên").foregroundColor(.secondary)
                Spacer()
            }
        }
    }

    private var allReport: some View {
        List {
            Section("Tổng quan") {
                LabeledContent("Tổng chi",
                               value: Formatters.currency(DataService.totalExpense(expenses)))
                LabeledContent("Tổng thu",
                               value: Formatters.currency(DataService.totalReceipts(receipts)))
                LabeledContent("Còn phải thu",
                               value: Formatters.currency(DataService.totalOutstanding(members: members)))
            }

            Section("Theo thành viên") {
                ForEach(DataService.debtList(members: members), id: \.0.id) { (m, debt) in
                    HStack {
                        Text(m.name)
                        Spacer()
                        Text(Formatters.currency(debt))
                            .foregroundColor(debt > 0 ? .red : .green)
                    }
                }
            }

            Section("Tất cả khoản chi (\(expenses.count))") {
                ForEach(expenses.sorted(by: { $0.date > $1.date })) { e in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(e.memo)
                            Text(Formatters.date(e.date)).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(Formatters.currency(e.amount)).foregroundColor(.red)
                    }
                }
            }

            Section("Tất cả khoản thu (\(receipts.count))") {
                ForEach(receipts.sorted(by: { $0.date > $1.date })) { r in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(r.member?.name ?? "?")
                            Text(Formatters.date(r.date)).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(Formatters.currency(r.amount)).foregroundColor(.green)
                    }
                }
            }
        }
    }

    // MARK: - Export

    func exportExcel() {
        do {
            let url = try ExportService.exportXLSX(
                members: members, expenses: expenses, receipts: receipts
            )
            exportURL = url
            showShare = true
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
