import SwiftUI
import SwiftData

struct MemberEditorView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    let editing: Member?

    @State private var name = ""
    @State private var phone = ""
    @State private var note = ""
    @State private var isLeader = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Họ tên", text: $name)
                    TextField("SĐT", text: $phone).keyboardType(.phonePad)
                    TextField("Ghi chú", text: $note)
                    Toggle("Là trưởng nhóm", isOn: $isLeader)
                }
            }
            .navigationTitle(editing == nil ? "Thêm thành viên" : "Sửa thành viên")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") { save() }.disabled(name.isEmpty)
                }
            }
            .onAppear {
                if let m = editing {
                    name = m.name; phone = m.phone; note = m.note; isLeader = m.isLeader
                }
            }
        }
    }

    func save() {
        if let m = editing {
            m.name = name; m.phone = phone; m.note = note; m.isLeader = isLeader
        } else {
            let m = Member(name: name, phone: phone, note: note, isLeader: isLeader)
            ctx.insert(m)
        }
        try? ctx.save()
        dismiss()
    }
}
