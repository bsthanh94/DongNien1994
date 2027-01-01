import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct MembersView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Member.name) private var members: [Member]
    @State private var showEditor = false
    @State private var editing: Member?
    @State private var showImporter = false
    @State private var importError: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(members) { m in
                    NavigationLink {
                        MemberDetailView(member: m)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                HStack {
                                    Text(m.name)
                                    if m.isLeader {
                                        Text("Trưởng nhóm").font(.caption).foregroundColor(.blue)
                                    }
                                }
                                if !m.phone.isEmpty {
                                    Text(m.phone).font(.caption).foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            Text(Formatters.currency(DataService.debt(for: m)))
                                .foregroundColor(DataService.debt(for: m) > 0 ? .red : .green)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            delete(m)
                        } label: { Label("Xoá", systemImage: "trash") }
                        Button {
                            editing = m
                            showEditor = true
                        } label: { Label("Sửa", systemImage: "pencil") }
                        .tint(.blue)
                    }
                }
            }
            .navigationTitle("Thành viên")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            editing = nil
                            showEditor = true
                        } label: { Label("Thêm thành viên", systemImage: "plus") }
                        Button {
                            showImporter = true
                        } label: { Label("Import Excel", systemImage: "square.and.arrow.down") }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
            .sheet(isPresented: $showEditor) {
                MemberEditorView(editing: editing)
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [UTType(filenameExtension: "xlsx") ?? .data]) { result in
                switch result {
                case .success(let url):
                    handleImport(url)
                case .failure(let err):
                    importError = err.localizedDescription
                }
            }
            .alert("Lỗi", isPresented: Binding(get: { importError != nil }, set: { _ in importError = nil })) {
                Button("OK", role: .cancel) { }
            } message: { Text(importError ?? "") }
        }
    }

    func delete(_ m: Member) {
        // Chặn xoá nếu đã có giao dịch
        if !m.shares.isEmpty || !m.receipts.isEmpty {
            importError = "Không thể xoá \(m.name): thành viên đã có giao dịch."
            return
        }
        ctx.delete(m)
        try? ctx.save()
    }

    func handleImport(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let rows = try MemberImportService.importMembers(from: url)
            for r in rows {
                let m = Member(name: r.name, phone: r.phone, note: r.note)
                ctx.insert(m)
            }
            try ctx.save()
        } catch {
            importError = error.localizedDescription
        }
    }
}
