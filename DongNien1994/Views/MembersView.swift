import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct MembersView: View {
    @Environment(\.modelContext) private var ctx
    @Query private var members: [Member]

    @State private var showEditor = false
    @State private var editing: Member?
    @State private var showImporter = false
    @State private var importError: String?

    @State private var searchText = ""
    @State private var isGridView = false
    @State private var sortAscending = true

    @State private var pendingDelete: Member?
    @State private var showDeleteConfirm = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    // MARK: - Computed
    private var filteredSorted: [Member] {
        var list = members

        let q = searchText.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(q) ||
                $0.phone.localizedCaseInsensitiveContains(q) ||
                $0.note.localizedCaseInsensitiveContains(q)
            }
        }

        // Sắp xếp theo vần tiếng Việt
        let locale = Locale(identifier: "vi_VN")
        list.sort { a, b in
            let cmp = a.name.compare(
                b.name,
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: locale
            )
            if cmp == .orderedSame {
                return a.createdAt < b.createdAt
            }
            return sortAscending ? (cmp == .orderedAscending) : (cmp == .orderedDescending)
        }
        return list
    }

    // MARK: - Body
    var body: some View {
        NavigationStack {
            Group {
                if isGridView {
                    gridContent
                } else {
                    listContent
                }
            }
            .searchable(text: $searchText, prompt: "Tìm theo tên, SĐT, ghi chú")
            .navigationTitle("Thành viên")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        sortAscending.toggle()
                    } label: {
                        Image(systemName: sortAscending ? "arrow.up.to.line" : "arrow.down.to.line")
                    }
                    .accessibilityLabel(sortAscending ? "Đang sắp xếp A→Z" : "Đang sắp xếp Z→A")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            isGridView.toggle()
                        } label: {
                            Label(
                                isGridView ? "Xem dạng danh sách" : "Xem dạng lưới",
                                systemImage: isGridView ? "list.bullet" : "square.grid.2x2"
                            )
                        }
                        Divider()
                        Button {
                            editing = nil
                            showEditor = true
                        } label: { Label("Thêm thành viên", systemImage: "person.badge.plus") }
                        Button {
                            showImporter = true
                        } label: { Label("Import Excel", systemImage: "square.and.arrow.down") }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showEditor) {
                MemberEditorView(editing: editing)
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [UTType(filenameExtension: "xlsx") ?? .data]
            ) { result in
                switch result {
                case .success(let url): handleImport(url)
                case .failure(let err): importError = err.localizedDescription
                }
            }
            .alert("Lỗi", isPresented: Binding(
                get: { importError != nil },
                set: { _ in importError = nil }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(importError ?? "")
            }
            .confirmationDialog(
                "Xoá thành viên?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { member in
                Button("Xoá \(member.name)", role: .destructive) {
                    ctx.delete(member)
                    try? ctx.save()
                }
                Button("Huỷ", role: .cancel) { }
            } message: { member in
                Text("Thành viên \"\(member.name)\" sẽ bị xoá vĩnh viễn.")
            }
        }
    }

    // MARK: - List
    @ViewBuilder
    private var listContent: some View {
        if filteredSorted.isEmpty {
            emptyState
        } else {
            List {
                ForEach(filteredSorted) { m in
                    NavigationLink {
                        MemberDetailView(member: m)
                    } label: {
                        memberRow(m)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            askDelete(m)
                        } label: { Label("Xoá", systemImage: "trash") }
                        Button {
                            editing = m
                            showEditor = true
                        } label: { Label("Sửa", systemImage: "pencil") }
                        .tint(.blue)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    // MARK: - Grid
    @ViewBuilder
    private var gridContent: some View {
        if filteredSorted.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVGrid(columns: gridColumns, spacing: 12) {
                    ForEach(filteredSorted) { m in
                        NavigationLink {
                            MemberDetailView(member: m)
                        } label: {
                            memberCard(m)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                editing = m
                                showEditor = true
                            } label: { Label("Sửa", systemImage: "pencil") }
                            Button(role: .destructive) {
                                askDelete(m)
                            } label: { Label("Xoá", systemImage: "trash") }
                        }
                    }
                }
                .padding()
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            searchText.isEmpty ? "Chưa có thành viên" : "Không tìm thấy",
            systemImage: searchText.isEmpty ? "person.3" : "magnifyingglass",
            description: Text(
                searchText.isEmpty
                ? "Bấm nút ⋯ để thêm thành viên hoặc import Excel"
                : "Không có thành viên nào khớp \"\(searchText)\""
            )
        )
    }

    // MARK: - Row / Card
    private func memberRow(_ m: Member) -> some View {
        HStack(spacing: 12) {
            avatar(m)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(m.name).font(.headline).lineLimit(1)
                    if m.isLeader {
                        Text("Trưởng nhóm")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                }
                if !m.phone.isEmpty {
                    Text(m.phone).font(.caption).foregroundColor(.secondary)
                }
            }
            Spacer(minLength: 6)
            let debt = DataService.debt(for: m)
            Text(Formatters.currency(debt))
                .font(.subheadline).fontWeight(.medium)
                .foregroundColor(debt > 0 ? .red : (debt < 0 ? .green : .secondary))
                .lineLimit(1)
        }
    }

    private func memberCard(_ m: Member) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                avatar(m)
                Spacer()
                if m.isLeader {
                    Image(systemName: "crown.fill").foregroundColor(.orange)
                }
            }
            Text(m.name).font(.headline).lineLimit(1)
            if !m.phone.isEmpty {
                Text(m.phone).font(.caption).foregroundColor(.secondary).lineLimit(1)
            }
            let debt = DataService.debt(for: m)
            Text(Formatters.currency(debt))
                .font(.subheadline).fontWeight(.medium)
                .foregroundColor(debt > 0 ? .red : (debt < 0 ? .green : .secondary))
                .lineLimit(1)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.separator).opacity(0.3), lineWidth: 0.5)
        )
    }

    private func avatar(_ m: Member) -> some View {
        let color = colorFor(m.name)
        return ZStack {
            Circle().fill(color).frame(width: 40, height: 40)
            Text(initials(m.name))
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
    }

    private func initials(_ name: String) -> String {
        let parts = name.split(separator: " ").map(String.init)
        guard let first = parts.first else { return "?" }
        if parts.count == 1 {
            return String(first.prefix(1)).uppercased()
        }
        let last = parts.last!
        return (String(first.prefix(1)) + String(last.prefix(1))).uppercased()
    }

    private func colorFor(_ name: String) -> Color {
        let palette: [Color] = [
            .blue, .green, .orange, .purple, .pink,
            .indigo, .teal, .red, .mint, .cyan
        ]
        var hash: UInt32 = 5381
        for scalar in name.unicodeScalars {
            hash = ((hash << 5) &+ hash) &+ UInt32(scalar.value)
        }
        return palette[Int(hash) % palette.count]
    }

    // MARK: - Actions
    private func askDelete(_ m: Member) {
        if !m.shares.isEmpty || !m.receipts.isEmpty {
            importError = "Không thể xoá \(m.name): thành viên đã có giao dịch."
            return
        }
        pendingDelete = m
        showDeleteConfirm = true
    }

    private func handleImport(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let rows = try MemberImportService.importMembers(from: url)
            for r in rows {
                ctx.insert(Member(name: r.name, phone: r.phone, note: r.note))
            }
            try ctx.save()
        } catch {
            importError = error.localizedDescription
        }
    }
}
