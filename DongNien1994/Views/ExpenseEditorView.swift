import SwiftUI
import SwiftData

struct ExpenseEditorView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Member.name) private var members: [Member]
    @Query(sort: \ExpenseCategory.name) private var categories: [ExpenseCategory]

    let editing: Expense?

    @State private var date: Date = Date()
    @State private var amount: Int = 0
    @State private var memo: String = ""
    @State private var selectedCategory: ExpenseCategory?
    @State private var selectedMemberIDs: Set<UUID> = []
    @State private var showAlert = false
    @State private var alertMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin") {
                    DatePicker("Ngày", selection: $date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "vi_VN"))
                    TextField("Số tiền", value: $amount, format: .number)
                        .keyboardType(.numberPad)
                    TextField("Mô tả", text: $memo)
                    Picker("Danh mục", selection: $selectedCategory) {
                        Text("Không chọn").tag(Optional<ExpenseCategory>.none)
                        ForEach(categories) { c in
                            Text(c.name).tag(Optional(c))
                        }
                    }
                }

                Section {
                    // ✅ FIX: dùng .buttonStyle(.borderless) cho từng button
                    // để SwiftUI List không gộp chung tap area
                    HStack(spacing: 12) {
                        Button {
                            selectedMemberIDs = Set(members.map { $0.id })
                        } label: {
                            Label("Chọn tất cả", systemImage: "checkmark.circle.fill")
                                .font(.subheadline)
                        }
                        .buttonStyle(.borderless)
                        .tint(.blue)

                        Spacer()

                        Button {
                            selectedMemberIDs = []
                        } label: {
                            Label("Bỏ chọn", systemImage: "xmark.circle")
                                .font(.subheadline)
                        }
                        .buttonStyle(.borderless)
                        .tint(.red)
                    }

                    ForEach(members) { m in
                        Button {
                            if selectedMemberIDs.contains(m.id) {
                                selectedMemberIDs.remove(m.id)
                            } else {
                                selectedMemberIDs.insert(m.id)
                            }
                        } label: {
                            HStack {
                                Image(systemName: selectedMemberIDs.contains(m.id)
                                      ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selectedMemberIDs.contains(m.id)
                                                     ? .blue : .secondary)
                                    .imageScale(.large)
                                Text(m.name)
                                if m.isLeader {
                                    Text("(Trưởng nhóm)")
                                        .font(.caption).foregroundColor(.blue)
                                }
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Người phải chia (\(selectedMemberIDs.count) người)")
                } footer: {
                    if amount > 0 && !selectedMemberIDs.isEmpty {
                        let (per, rem) = DataService.splitEvenly(
                            total: amount,
                            count: selectedMemberIDs.count
                        )
                        Text("Mỗi người: \(Formatters.currency(per)) • Dư \(rem) đồng (người cuối chịu)")
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Button("Lưu") { save() }
                        .disabled(amount <= 0 || selectedMemberIDs.isEmpty || memo.isEmpty)
                }
            }
            .navigationTitle(editing == nil ? "Thêm khoản chi" : "Sửa khoản chi")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
            }
            .onAppear { loadExisting() }
            .alert("Thông báo", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            } message: { Text(alertMsg) }
        }
    }

    func loadExisting() {
        guard let e = editing else { return }
        date = e.date
        amount = e.amount
        memo = e.memo
        selectedCategory = categories.first(where: { $0.id == e.categoryID })
        selectedMemberIDs = Set(e.shares.compactMap { $0.member?.id })
    }

    func save() {
        let participants = members.filter { selectedMemberIDs.contains($0.id) }
        let count = participants.count
        let (per, rem) = DataService.splitEvenly(total: amount, count: count)

        if let existing = editing {
            existing.date = date
            existing.amount = amount
            existing.memo = memo
            existing.categoryID = selectedCategory?.id
            existing.categoryName = selectedCategory?.name ?? "Khác"
            for s in existing.shares {
                ctx.delete(s)
            }
            existing.shares.removeAll()
            for (i, m) in participants.enumerated() {
                let amt = i == count - 1 ? per + rem : per
                let s = ExpenseShare(member: m, amount: amt)
                s.expense = existing
                ctx.insert(s)
                existing.shares.append(s)
            }
        } else {
            let e = Expense(date: date, amount: amount, memo: memo, category: selectedCategory)
            ctx.insert(e)
            for (i, m) in participants.enumerated() {
                let amt = i == count - 1 ? per + rem : per
                let s = ExpenseShare(member: m, amount: amt)
                s.expense = e
                ctx.insert(s)
                e.shares.append(s)
            }
        }
        try? ctx.save()
        dismiss()
    }
}
