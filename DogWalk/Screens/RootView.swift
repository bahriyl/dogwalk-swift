import SwiftUI

struct RootView: View {
    @State private var selectedRole: UserRole? = nil
    @State private var isRestoringSession = true
    private let authService = AuthService.shared

    var body: some View {
        Group {
            if let role = selectedRole {
                MainTabView(role: role) {
                    authService.logout()
                    selectedRole = nil
                }
            } else if isRestoringSession {
                ProgressView("Loading...")
                    .progressViewStyle(.circular)
            } else {
                LoginView { role in
                    selectedRole = role
                }
            }
        }
        .task {
            await restoreSessionIfNeeded()
        }
        .background(Color.warmBG.ignoresSafeArea())
    }

    private func restoreSessionIfNeeded() async {
        guard isRestoringSession else { return }
        if let user = await authService.restoreSession() {
            await MainActor.run {
                selectedRole = user.role
            }
        }
        await MainActor.run {
            isRestoringSession = false
        }
    }
}

#Preview {
    RootView()
}
