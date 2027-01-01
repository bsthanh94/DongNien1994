import SwiftUI
import SwiftData

@main
struct DongNien1994App: App {
    @StateObject private var authManager = AuthManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authManager)
        }
        .modelContainer(for: [
            Member.self,
            ExpenseCategory.self,
            Expense.self,
            ExpenseShare.self,
            Receipt.self
        ])
    }
}

struct RootView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        if authManager.isUnlocked {
            ContentView()
        } else {
            LockView()
        }
    }
}
