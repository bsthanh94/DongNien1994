import SwiftUI
import SwiftData

struct MemberDetailView: View {
    @Environment(\.modelContext) private var ctx
    let member: Member

    @State private var showReceiptEditor = false
    @State private var editingReceipt: Receipt?
    @State private var pendingDeleteReceipt: Receipt?
    @State private var showDeleteReceiptConfirm = false

    var body: some View {
        List {
            Section("Thông tin") {
                LabeledContent("Họ tên", value: member.name)
                if !member.phone.isEmpty {
                    LabeledContent("SĐT", value: member.phone)
                }
                if !member.note.isEmpty {
                    LabeledContent("Ghi chú", value: member.note)
                }
                if member.isLeader {
                    LabeledContent("Vai trò", value: "Trưởng nhóm")
                }
            }

            Section("Công nợ") {
                LabeledContent("Tổng phải chia",
                               value: Formatters.currency(DataService.totalShared(for: member)))
                LabeledContent("Tổng đã nộp",
                               value: Formatters.currency(DataService.totalPaid(for: member)))
                let d = DataService.debt(for: member)
                LabeledContent("Còn nợ") {
                    Text(Formatters.currency(d))
                        .foregroundColor(d > 0 ? .red : .green).bold()
                }
            }

            Section("Các khoản phải chia (\(member.shares.count))") {
                if member.shares.isEmpty {
                    Text("Chưa có").foregroundColor(.secondary)
                } else {
                    ForEach(member.shares) { s in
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
            }

            Section("Các khoản đã nộp (\(member.receipts.count))") {
                if member.receipts.isEmpty {
                    Text("Chưa có").foregroundColor(.secondary)
                } else {
                    ForEach(member.receipts) { r in
                        Button {
                            editingReceipt = r
                            showReceiptEditor = true
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(r.note.isEmpty ? "(Không ghi chú)" : r.note)
                                    Text(Formatters.date(r.date))
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(Formatters.currency(r.amount)).foregroundColor(.green)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDeleteReceipt = r
                                showDeleteReceiptConfirm = true
                            } label: {
                                Label("Xoá", systemImage: "trash")
                            }
                            Button {
                                editingReceipt = r
                                showReceiptEditor = true
                            } label: {
                                Label("Sửa", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                    }
                }
                Button {
                    editingReceipt = nil
                    showReceiptEditor = true
                } label: { Label("Thêm khoản thu", systemImage: "plus") }
            }
        }
        .navigationTitle(member.name)
        .sheet(isPresented: $showReceiptEditor) {
            ReceiptEditorView(member: member, editing: editingReceipt)
        }
        .confirmationDialog(
            "Xoá khoản thu?",
            isPresented: $showDeleteReceiptConfirm,
            titleVisibility: .visible,
            presenting: pendingDeleteReceipt
        ) { r in
            Button("Xoá", role: .destructive) {
                ctx.delete(r)
                try? ctx.save()
            }
            Button("Huỷ", role: .cancel) { }
        } message: { r in
            Text("Khoản thu \(Formatters.currency(r.amount)) ngày \(Formatters.date(r.date)) sẽ bị xoá vĩnh viễn.")
        }
    }
}
