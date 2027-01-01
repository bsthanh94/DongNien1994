import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \ExpenseCategory.name) private var categories: [ExpenseCategory]
    @State private var showEditor = false
    @State private var editing: ExpenseCategory?

    var body: some View {
        List {
            ForEach(categories) { c in
                Button {
                    editing = c
                    showEditor = true
                } label: {
                    VStack(alignment: .leading) {
                        Text(c.name)
                        if !c.note.isEmpty {
                            Text(c.note).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .onDelete { idx in
                for i in idx { ctx.delete(categories[i]) }
                try? ctx.save()
            }
        }
        .navigationTitle("Danh mục chi")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editing = nil
                    showEditor = true
                } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showEditor) {
            CategoryEditorView(editing: editing)
        }
        .onAppear {
            if categories.isEmpty {
                seedDefaults()
            }
        }
    }

    func seedDefaults() {
        let defaults: [(String, String)] = [
            ("Tiền lễ", "Cưới hỏi, tang lễ, thăm hỏi"),
            ("Tiền chơi người ốm", "Thăm người ốm"),
            ("Liên hoan", "Ăn uống, họp mặt"),
            ("Đi lại", "Chi phí di chuyển"),
            ("Khác", "")
        ]
        for (name, note) in defaults {
            ctx.insert(ExpenseCategory(name: name, note: note))
        }
        try? ctx.save()
    }
}
