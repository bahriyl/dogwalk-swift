import Foundation

enum ChatServiceError: LocalizedError {
    case notAuthenticated
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "You need to log in again."
        case .invalidResponse:  return "Unexpected server response."
        case .server(let msg):  return msg
        }
    }
}

/// Service responsible for loading chats & messages from Flask backend.
final class ChatService {
    static let shared = ChatService()

    private let session: URLSession
    private let baseURL: URL
    private let jsonDecoder = JSONDecoder()
    private let jsonEncoder = JSONEncoder()

    private init(session: URLSession = .shared) {
        self.session = session
        // Re-use same base URL as AuthService, e.g. http://127.0.0.1:5000/api
        self.baseURL = AuthService.shared.apiBaseURL
        jsonDecoder.keyDecodingStrategy = .convertFromSnakeCase
    }

    // MARK: - Public API

    func fetchThreads() async throws -> [ChatThread] {
        let request = try await authorizedRequest(path: "chats", method: "GET")
        struct Envelope: Decodable {
            var ok: Bool?
            var items: [ChatSummaryDTO]?
            var chats: [ChatSummaryDTO]?
        }

        let envelope: Envelope = try await send(request, decoding: Envelope.self)
        let list = envelope.items ?? envelope.chats ?? []
        let currentEmail = AuthService.shared.cachedUserEmail() ?? ""
        return list.map { $0.toChatThread(currentUserEmail: currentEmail) }
    }

    func fetchMessages(chatId: String) async throws -> [ChatMessage] {
        let request = try await authorizedRequest(path: "chats/\(chatId)/messages", method: "GET")

        // Match backend shape: { ok: true, items: [...] }
        struct Envelope: Decodable {
            var ok: Bool?
            var items: [MessageDTO]?
        }

        let envelope: Envelope = try await send(request, decoding: Envelope.self)
        let dtoList = envelope.items ?? []
        let currentEmail = AuthService.shared.cachedUserEmail() ?? ""

        return dtoList.map { dto in
            dto.toChatMessage(currentUserEmail: currentEmail)
        }
    }

    func sendMessage(chatId: String, text: String) async throws -> ChatMessage {
        struct Body: Encodable { let text: String }

        var request = try await authorizedRequest(path: "chats/\(chatId)/messages", method: "POST")
        let payload = Body(text: text)
        request.httpBody = try jsonEncoder.encode(payload)

        // backend returns {"ok": true, "item": {...}} or direct message object
        struct Envelope: Decodable {
            var ok: Bool?
            var item: MessageDTO?
        }

        let currentEmail = AuthService.shared.cachedUserEmail() ?? ""

        do {
            let env: Envelope = try await send(request, decoding: Envelope.self)
            if let dto = env.item {
                return dto.toChatMessage(currentUserEmail: currentEmail)
            }
            throw ChatServiceError.invalidResponse
        } catch ChatServiceError.invalidResponse {
            // maybe backend returns bare DTO array or single DTO
            let dto: MessageDTO = try await send(request, decoding: MessageDTO.self)
            return dto.toChatMessage(currentUserEmail: currentEmail)
        }
    }

    // MARK: - Helpers

    private func authorizedRequest(path: String, method: String) async throws -> URLRequest {
        guard let token = AuthService.shared.cachedAccessToken() else {
            throw ChatServiceError.notAuthenticated
        }

        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func send<T: Decodable>(_ request: URLRequest, decoding: T.Type) async throws -> T {
#if DEBUG
        print("[ChatService] \(request.httpMethod ?? "GET") \(request.url?.absoluteString ?? "")")
#endif
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatServiceError.invalidResponse
        }

        if http.statusCode == 401 {
            // Try refresh & retry once
            let newToken = try await AuthService.shared.refreshStoredAccessToken()
            var retry = request
            retry.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
            let (data2, response2) = try await session.data(for: retry)
            guard let http2 = response2 as? HTTPURLResponse, (200..<300).contains(http2.statusCode) else {
                throw ChatServiceError.notAuthenticated
            }
            return try jsonDecoder.decode(T.self, from: data2)
        }

        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "Request failed."
#if DEBUG
            print("[ChatService] error \(http.statusCode): \(message)")
#endif
            throw ChatServiceError.server(message)
        }

        return try jsonDecoder.decode(T.self, from: data)
    }
}

// MARK: - DTOs mapping

/// Adjust these fields if your Flask JSON differs.
private struct ChatSummaryDTO: Decodable {
    var id: String
    var ownerEmail: String?
    var walkerEmail: String?
    var lastMessage: String?
    var updatedAt: String?
    var dogName: String?
    var unreadOwner: Int?
    var unreadWalker: Int?

    func toChatThread(currentUserEmail: String) -> ChatThread {
        let owner = ownerEmail ?? ""
        let walker = walkerEmail ?? ""

        let peerEmail: String
        if currentUserEmail.lowercased() == owner.lowercased() {
            peerEmail = walker
        } else {
            peerEmail = owner
        }

        let name = peerEmail.isEmpty ? "Chat" : peerEmail
        let msg = lastMessage ?? "Tap to view conversation"

        let time: String
        if let updatedAt, let d = ISO8601DateFormatter().date(from: updatedAt) {
            time = DateFormatter.chatTime.string(from: d)
        } else {
            time = ""
        }

        let unread: Int
        if currentUserEmail.lowercased() == owner.lowercased() {
            unread = unreadOwner ?? 0
        } else {
            unread = unreadWalker ?? 0
        }

        return ChatThread(
            chatId: id,
            peerName: name,
            lastMessage: msg,
            timeLabel: time,
            avatarSymbol: "person.circle",
            dogName: dogName,
            unread: unread,
            isOnline: false
        )
    }
}

private struct MessageDTO: Decodable {
    var id: String
    var chatId: String?
    var walkId: String?
    var senderEmail: String
    var senderRole: String?
    var text: String
    var createdAt: String?

    func toChatMessage(currentUserEmail: String) -> ChatMessage {
        let isMe = senderEmail.lowercased() == currentUserEmail.lowercased()
        let date: Date
        if let createdAt, let d = ISO8601DateFormatter().date(from: createdAt) {
            date = d
        } else {
            date = Date()
        }
        return ChatMessage(isMe: isMe, kind: .text(text), timestamp: date)
    }
}

// MARK: - DateFormatter helper

private extension DateFormatter {
    static let chatTime: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.dateStyle = .short
        df.timeStyle = .short
        return df
    }()
}
