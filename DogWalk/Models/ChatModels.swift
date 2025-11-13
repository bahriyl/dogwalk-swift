// Models/ChatModels.swift
import Foundation

struct ChatThread: Identifiable, Hashable {
    let id = UUID()
    var chatId: String          // <-- backend chat ID
    var peerName: String
    var lastMessage: String
    var timeLabel: String       // "10:42 AM", "Yesterday"
    var avatarSymbol: String = "person.circle"
    var dogName: String? = nil
    var unread: Int = 0
    var isOnline: Bool = false
}

enum MsgKind: Hashable {
    case text(String)
    case photo(String)      // asset name
    case location(String)   // location title
}

struct ChatMessage: Identifiable, Hashable {
    let id = UUID()
    var isMe: Bool
    var kind: MsgKind
    var timestamp: Date = .now
}

enum PreviewChatData {
    static let threads: [ChatThread] = [
        .init(
            chatId: "demo-1",
            peerName: "Jane & Buddy",
            lastMessage: "Hey! Are you free for a walk tomorrow?",
            timeLabel: "10:42 AM",
            avatarSymbol: "person.circle",
            dogName: "Buddy",
            unread: 2,
            isOnline: false
        ),
        .init(
            chatId: "demo-2",
            peerName: "Tom & Luna",
            lastMessage: "Sounds good, see you then!",
            timeLabel: "Yesterday",
            avatarSymbol: "person.circle",
            dogName: "Luna",
            unread: 0,
            isOnline: false
        ),
        .init(
            chatId: "demo-3",
            peerName: "Maria & Pip",
            lastMessage: "Pip had a great time today!",
            timeLabel: "Tuesday",
            avatarSymbol: "person.circle",
            dogName: "Pip",
            unread: 0,
            isOnline: true
        )
    ]

    static let messages: [ChatMessage] = [
        .init(isMe: false, kind: .text("Hi there! Just wanted to confirm our walk for Buddy tomorrow at 3 PM.")),
        .init(isMe: true,  kind: .text("Hi Jane! Yes, sounds perfect. See you then!")),
        .init(isMe: false, kind: .photo("dog1")),
        .init(isMe: false, kind: .text("He's very excited!")),
        .init(isMe: false, kind: .location("View Location"))
    ]
}
