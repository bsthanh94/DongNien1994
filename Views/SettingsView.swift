import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var ctx
    @EnvironmentObject var authManager: AuthManager

    @Query private var members: [Member]
    @Query private var categories: [ExpenseCategory]
    @Query private var expenses: [Expense]
    @Query private var receipts: [Receipt]

    @State private var showShare = false
    @State private var shareURL: URL?
    @State private var showFilePicker = false
    @State private var alertMsg = ""
    @State private var showAlert = false
    @State private var showRestoreConfirm = false
    @State private var pendingRestoreURL: URL?

    var body: some View {
        NavigationStack {
            List {
                Section("Danh mục chi") {
                    NavigationLink {
                        CategoryListView()
                    } label: {
                        Label("Quản lý danh mục (\(categories.count))", systemImage: "tag")
                    }
                }

                Section("Sao lưu & Đồng bộ") {
                    Button {
                        backupToFile()
                    } label: {
                        Label("Backup (JSON)", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showFilePicker = true
                    } label: {
                        Label("Restore từ file JSON", systemImage: "square.and.arrow.down")
                    }
                    Text("💡 Để đồng bộ iCloud Drive: sau khi bấm Backup, chọn 'Lưu vào Files' → chọn thư mục iCloud Drive.")
                        .font(.caption).foregroundColor(.secondary)
                }

                Section("Bảo mật") {
                    Button {
                        authManager.lock()
                    } label: {
                        Label("Khóa ứng dụng ngay", systemImage: "lock.fill")
                    }
                }

                Section("Nguy hiểm") {
                    Button(role: .destructive) {
                        alertMsg = "Bạn có chắc muốn xóa TOÀN BỘ dữ liệu?"
                        showAlert = true
                    } label: {
                        Label("Xóa toàn bộ dữ liệu", systemImage: "trash")
                    }
                }

                Section("Thông tin") {
                    LabeledContent("Phiên bản", value: "1.0")
                    LabeledContent("Thành viên", value: "\(members.count)")
                    LabeledContent("Khoản chi", value: "\(expenses.count)")
                    LabeledContent("Khoản thu", value: "\(receipts.count)")
                }
            }
            .navigationTitle("Cài đặt")
            .sheet(isPresented: $showShare) {
                if let url = shareURL { ShareSheet(items: [url]) }
            }
            .fileImporter(isPresented: $showFilePicker,
                          allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    pendingRestoreURL = url
                    showRestoreConfirm = true
                case .failure(let err):
                    alertMsg = err.localizedDescription
                    showAlert = true
                }
            }
            .confirmationDialog(
                "Restore sẽ GHI ĐÈ toàn bộ dữ liệu hiện tại. Tiếp tục?",
                isPresented: $showRestoreConfirm,
                titleVisibility: .visible
            ) {
                Button("Restore (Ghi đè)", role: .destructive) {
                    if let url = pendingRestoreURL { doRestore(url) }
                }
                Button("Hủy", role: .cancel) { }
            }
            .alert("Thông báo", isPresented: $showAlert) {
                if alertMsg.contains("XÓA TOÀN BỘ") {
                    Button("Xóa hết", role: .destructive) { wipeAll() }
                    Button("Hủy", role: .cancel) { }
                } else {
                    Button("OK", role: .cancel) { }
                }
            } message: { Text(alertMsg) }
        }
    }

    func backupToFile() {
        do {
            let backup = BackupService.makeBackup(
                members: members, categories: categories,
                expenses: expenses, receipts: receipts
            )
            let url = try BackupService.writeBackup(backup)
            shareURL = url
            showShare = true
        } catch {
            alertMsg = error.localizedDescription
            showAlert = true
        }
    }

    func doRestore(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let backup = try BackupService.readBackup(from: url)
            try BackupService.restore(backup, context: ctx)
            alertMsg = "Restore thành công."
            showAlert = true
        } catch {
            alertMsg = "Lỗi: \(error.localizedDescription)"
            showAlert = true
        }
    }

    func wipeAll() {
        try? ctx.delete(model: ExpenseShare.self)
        try? ctx.delete(model: Expense.self)
        try? ctx.delete(model: Receipt.self)
        try? ctx.delete(model: Member.self)
        try? ctx.delete(model: ExpenseCategory.self)
        try? ctx.save()
    }
}
