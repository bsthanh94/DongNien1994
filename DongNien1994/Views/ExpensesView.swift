import SwiftUI
import SwiftData

struct ExpensesView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]

    @State private var showEditor = false
    @State private var editing: Expense?
    @State private var pendingDelete: Expense?
    @State private var showDeleteConfirm = false

    var grouped: [(Date, [Expense])] {
        let g = Dictionary(grouping: expenses) {
            Calendar.current.startOfDay(for: $0.date)
        }
        return g.sorted { $0.key > $1.key }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(grouped, id: \.0) { (date, list) in
                    Section {
                        ForEach(list) { e in
                            Button {
                                editing = e
                                showEditor = true
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(e.memo).font(.headline)
                                        Text("\(e.categoryName) • \(e.shares.count) người")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Text(Formatters.currency(e.amount))
                                        .foregroundColor(.red)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    pendingDelete = e
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Xoá", systemImage: "trash")
                                }
                                Button {
                                    editing = e
                                    showEditor = true
                                } label: {
                                    Label("Sửa", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    } header: {
                        HStack {
                            Text(Formatters.date(date))
                            Spacer()
                            Text(Formatters.currency(list.reduce(0) { $0 + $1.amount }))
                                .font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("Khoản chi")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editing = nil
                        showEditor = true
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showEditor) {
                ExpenseEditorView(editing: editing)
            }
            .confirmationDialog(
                "Xoá khoản chi?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { e in
                Button("Xoá", role: .destructive) {
                    ctx.delete(e)
                    try? ctx.save()
                }
                Button("Huỷ", role: .cancel) { }
            } message: { e in
                Text("Khoản chi \"\(e.memo)\" (\(Formatters.currency(e.amount))) sẽ bị xoá vĩnh viễn.")
            }
        }
    }
}
