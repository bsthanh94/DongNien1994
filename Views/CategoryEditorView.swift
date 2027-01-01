import SwiftUI
import SwiftData

struct CategoryEditorView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    let editing: ExpenseCategory?

    @State private var name = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Tên danh mục", text: $name)
                TextField("Ghi chú", text: $note)
            }
            .navigationTitle(editing == nil ? "Thêm danh mục" : "Sửa danh mục")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") { save() }.disabled(name.isEmpty)
                }
            }
            .onAppear {
                if let c = editing { name = c.name; note = c.note }
            }
        }
    }

    func save() {
        if let c = editing {
            c.name = name; c.note = note
        } else {
            ctx.insert(ExpenseCategory(name: name, note: note))
        }
        try? ctx.save()
        dismiss()
    }
}
