import Foundation
import LocalAuthentication
import SwiftUI

@MainActor
final class AuthManager: ObservableObject {
    @Published var isUnlocked = false
    @Published var lastError: String?

    func authenticate() {
        let context = LAContext()
        var error: NSError?

        // Ưu tiên Face ID / Touch ID, fallback passcode
        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Mở khóa ứng dụng Đồng niên 1994"
            ) { success, err in
                DispatchQueue.main.async {
                    if success {
                        self.isUnlocked = true
                        self.lastError = nil
                    } else {
                        self.lastError = err?.localizedDescription
                    }
                }
            }
        } else {
            // Không có biometrics/passcode (VD: simulator chưa set) -> mở khóa
            self.isUnlocked = true
        }
    }

    func lock() {
        isUnlocked = false
    }
}
