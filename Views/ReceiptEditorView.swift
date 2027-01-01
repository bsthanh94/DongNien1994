import SwiftUI
import SwiftData

struct ReceiptEditorView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    let member: Member
    let editing: Receipt?

    @State private var date = Date()
    @State private var amount = 0
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Ngày", selection: $date, displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "vi_VN"))
                TextField("Số tiền", value: $amount, format: .number)
                    .keyboardType(.numberPad)
                TextField("Ghi chú", text: $note)
            }
            .navigationTitle(editing == nil ? "Thêm khoản thu" : "Sửa khoản thu")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") { save() }.disabled(amount <= 0)
                }
            }
            .onAppear {
                if let r = editing {
                    date = r.date; amount = r.amount; note = r.note
                }
            }
        }
    }

    func save() {
        if let r = editing {
            r.date = date; r.amount = amount; r.note = note
        } else {
            let r = Receipt(date: date, amount: amount, note: note, member: member)
            ctx.insert(r)
            member.receipts.append(r)
        }
        try? ctx.save()
        dismiss()
    }
}
