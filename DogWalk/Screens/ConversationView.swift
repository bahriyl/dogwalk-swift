// Screens/ConversationView.swift
import SwiftUI

struct ConversationView: View {
    var thread: ChatThread

    @State private var messages: [ChatMessage] = []
    @State private var draft: String = ""
    @State private var isLoading = false
    @State private var sendError: String?

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                Avatar(symbol: "person.circle.fill", size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(thread.peerName).font(AppFont.h1)
                    Text("TODAY").font(AppFont.body).foregroundStyle(.primary.opacity(0.6))
                }
                Spacer()
            }
            .padding(16)

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        if isLoading && messages.isEmpty {
                            ProgressView().padding(.top, 40)
                        } else {
                            ForEach(messages) { msg in
                                ChatBubble(message: msg)
                                    .id(msg.id)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            if let sendError {
                Text(sendError)
                    .font(AppFont.body)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 16)
            }

            Divider()

            // Input
            ChatInputBar(text: $draft) {
                Task { await sendCurrentDraft() }
            }
        }
        .background(Color.warmBG.ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
        .task { await loadMessages() }
    }

    // MARK: - Networking

    private func loadMessages() async {
        isLoading = true
        sendError = nil
        do {
            messages = try await ChatService.shared.fetchMessages(chatId: thread.chatId)
        } catch {
            print("[ConversationView] loadMessages error:", error)
            sendError = error.localizedDescription
        }
        isLoading = false
    }

    private func sendCurrentDraft() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let sendingText = text
        draft = ""
        sendError = nil

        do {
            let sent = try await ChatService.shared.sendMessage(chatId: thread.chatId, text: sendingText)
            messages.append(sent)
        } catch {
            print("[ConversationView] send error:", error)
            sendError = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        ConversationView(thread: PreviewChatData.threads[0])
    }
}
