import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Tổng quan", systemImage: "house.fill") }
            ExpensesView()
                .tabItem { Label("Khoản chi", systemImage: "cart.fill") }
            MembersView()
                .tabItem { Label("Thành viên", systemImage: "person.3.fill") }
            ReportsView()
                .tabItem { Label("Báo cáo", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("Cài đặt", systemImage: "gearshape.fill") }
        }
    }
}
