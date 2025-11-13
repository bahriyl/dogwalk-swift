import SwiftUI

struct MainTabView: View {
    var role: UserRole
    var onLogout: () -> Void

    var body: some View {
        TabView {
            if role == .walker {
                NavigationStack { AvailableWalksView().appTheme() }
                    .tabItem { Label("Available", systemImage: "pawprint.circle")}
                NavigationStack { WalkerDashboardView().appTheme() }
                    .tabItem { Label("Dashboard", systemImage: "chart.line.uptrend.xyaxis") }
                NavigationStack { WalkHistoryView(role: role).appTheme() }
                    .tabItem { Label("History", systemImage: "clock") }
            } else {
                NavigationStack { SelectPetView().appTheme() }
                    .tabItem { Label("Book", systemImage: "pawprint.circle") }
                NavigationStack { MyDogsView().appTheme() }
                    .tabItem { Label("My Dogs", systemImage: "dog")}
                NavigationStack { WalkHistoryView(role: role).appTheme() }
                    .tabItem { Label("History", systemImage: "clock") }
            }

            NavigationStack { MessagesListView().appTheme() }
                .tabItem { Label("Chats", systemImage: "bubble.left.and.bubble.right") }

            NavigationStack {
                ProfileView(role: role, onLogout: onLogout)
                    .navigationTitle("Profile")
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

private struct ProfileView: View {
    var role: UserRole
    var onLogout: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            Text("Logged in as \(role.title)")
                .font(AppFont.body)
            Button(action: onLogout) {
                Text("Logout")
                    .font(AppFont.button)
                    .padding(.horizontal, 18)
                    .frame(height: 48)
                    .foregroundStyle(.white)
                    .background(Color.coralAction)
                    .clipShape(Capsule())
            }
            Spacer()
        }
        .padding()
        .background(Color.warmBG.ignoresSafeArea())
    }
}

#Preview {
    Group {
        MainTabView(role: .walker, onLogout: {})
        MainTabView(role: .owner, onLogout: {})
    }
}
