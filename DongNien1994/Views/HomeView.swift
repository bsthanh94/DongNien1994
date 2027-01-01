import SwiftUI
import SwiftData

struct HomeView: View {
    @Query private var members: [Member]
    @Query private var expenses: [Expense]
    @Query private var receipts: [Receipt]

    var body: some View {
        NavigationStack {
            List {
                Section("Tổng quan") {
                    row("Tổng chi", Formatters.currency(DataService.totalExpense(expenses)), .red)
                    row("Tổng đã thu", Formatters.currency(DataService.totalReceipts(receipts)), .green)
                    row("Còn phải thu", Formatters.currency(DataService.totalOutstanding(members: members)), .orange)
                }

                Section("Công nợ từng người") {
                    if members.isEmpty {
                        Text("Chưa có thành viên. Vào tab Thành viên để thêm.")
                            .foregroundColor(.secondary)
                    } else {
                        let list = DataService.debtList(members: members)
                        ForEach(list, id: \.0.id) { (m, debt) in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(m.name)
                                    if m.isLeader {
                                        Text("Trưởng nhóm").font(.caption).foregroundColor(.blue)
                                    }
                                }
                                Spacer()
                                Text(Formatters.currency(debt))
                                    .foregroundColor(debt > 0 ? .red : (debt < 0 ? .green : .secondary))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Đồng niên 1994")
        }
    }

    func row(_ title: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundColor(color).bold()
        }
    }
}
