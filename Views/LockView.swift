import SwiftUI

struct LockView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 80))
                .foregroundColor(.accentColor)
            Text("Đồng niên 1994")
                .font(.title).bold()
            Text("Ứng dụng được khóa")
                .foregroundColor(.secondary)

            if let err = authManager.lastError {
                Text(err).font(.footnote).foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                authManager.authenticate()
            } label: {
                Label("Mở khóa bằng Face ID", systemImage: "faceid")
                    .padding()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .onAppear {
            authManager.authenticate()
        }
    }
}
