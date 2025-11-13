// Screens/MessagesListView.swift
import SwiftUI

struct MessagesListView: View {
    @State private var search: String = ""
    @State private var threads: [ChatThread] = []
    @State private var isLoading = false
    @State private var loadError: String?

    private var filtered: [ChatThread] {
        if search.trimmingCharacters(in: .whitespaces).isEmpty { return threads }
        return threads.filter {
            $0.peerName.localizedCaseInsensitiveContains(search) ||
            $0.lastMessage.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // Title bar
                HStack {
                    Color.clear.frame(width: 24, height: 24)
                    Spacer()
                    Text("Messages").font(AppFont.h1)
                    Spacer()
                    Color.clear.frame(width: 24, height: 24)
                }
                .padding(.horizontal, 4)

                // Search
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search conversations", text: $search)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }

                if isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else {
                    // List
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(filtered) { t in
                                NavigationLink {
                                    ConversationView(thread: t)
                                } label: {
                                    ChatListRow(thread: t)
                                }
                                .buttonStyle(.plain)
                            }

                            if let loadError {
                                Text(loadError)
                                    .font(AppFont.body)
                                    .foregroundStyle(.red)
                                    .multilineTextAlignment(.center)
                                    .padding(.top, 12)
                            }

                            // Empty state
                            if filtered.isEmpty && loadError == nil {
                                VStack(spacing: 10) {
                                    Image(systemName: "text.bubble")
                                        .font(.system(size: 36))
                                        .foregroundStyle(.secondary)
                                    Text("No Messages Yet").font(AppFont.h1)
                                    Text("Start a conversation to coordinate your first walk!")
                                        .font(AppFont.body).foregroundStyle(.primary.opacity(0.7))
                                        .multilineTextAlignment(.center)
                                }
                                .padding(24)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .padding(16)
            .background(Color.warmBG.ignoresSafeArea())
            .task { await loadThreads() }
        }
    }

    private func loadThreads() async {
        isLoading = true
        loadError = nil
        do {
            threads = try await ChatService.shared.fetchThreads()
        } catch {
            print("[MessagesListView] loadThreads error:", error)
            loadError = error.localizedDescription
        }
        isLoading = false
    }
}

#Preview {
    MessagesListView()
}
