import Foundation

struct Walk: Codable, Identifiable, Equatable {
    let id: String
    let ownerEmail: String
    let petId: String?
    let district: String
    let startAt: Date?
    let status: WalkStatus
    let candidateWalkerEmail: String?
    let walkerEmail: String?
    let chatId: String?
    let notes: String?
    let createdAt: Date?
    let updatedAt: Date?
    let applications: [WalkApplication]

    private enum CodingKeys: String, CodingKey {
        case id
        case ownerEmail
        case petId
        case district
        case startAt
        case status
        case candidateWalkerEmail
        case walkerEmail
        case chatId
        case notes
        case createdAt
        case updatedAt
        case applications
    }

    var pendingApplications: [WalkApplication] {
        applications.filter { $0.status == .pendingOwner }
    }

    func application(for walkerEmail: String?) -> WalkApplication? {
        guard let walkerEmail else { return nil }
        return applications.first { $0.walkerEmail == walkerEmail }
    }

    init(id: String,
         ownerEmail: String,
         petId: String?,
         district: String,
         startAt: Date?,
         status: WalkStatus,
         candidateWalkerEmail: String?,
         walkerEmail: String?,
         chatId: String?,
         notes: String?,
         createdAt: Date?,
         updatedAt: Date?,
         applications: [WalkApplication]) {
        self.id = id
        self.ownerEmail = ownerEmail
        self.petId = petId
        self.district = district
        self.startAt = startAt
        self.status = status
        self.candidateWalkerEmail = candidateWalkerEmail
        self.walkerEmail = walkerEmail
        self.chatId = chatId
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.applications = applications
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        ownerEmail = try container.decode(String.self, forKey: .ownerEmail)
        petId = try container.decodeIfPresent(String.self, forKey: .petId)
        district = try container.decode(String.self, forKey: .district)
        startAt = try container.decodeIfPresent(Date.self, forKey: .startAt)
        status = try container.decode(WalkStatus.self, forKey: .status)
        candidateWalkerEmail = try container.decodeIfPresent(String.self, forKey: .candidateWalkerEmail)
        walkerEmail = try container.decodeIfPresent(String.self, forKey: .walkerEmail)
        chatId = try container.decodeIfPresent(String.self, forKey: .chatId)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        applications = try container.decodeIfPresent([WalkApplication].self, forKey: .applications) ?? []
    }
}

enum WalkStatus: String, Codable {
    case open
    case pendingOwner = "pending_owner"
    case confirmed
    case canceled
    case declined

    var displayTitle: String {
        switch self {
        case .open: return "Open"
        case .pendingOwner: return "Pending Owner"
        case .confirmed: return "Confirmed"
        case .canceled: return "Canceled"
        case .declined: return "Declined"
        }
    }
}

struct WalkApplication: Codable, Identifiable, Equatable {
    let id: String
    let walkerEmail: String
    let status: WalkApplicationStatus
    let chatId: String?
    let createdAt: Date?
    let updatedAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id = "_id"
        case walkerEmail
        case status
        case chatId
        case createdAt
        case updatedAt
    }
}

enum WalkApplicationStatus: String, Codable {
    case pendingOwner = "pending_owner"
    case accepted
    case declined
    case canceled
}

struct ChatSummary: Codable, Identifiable, Equatable {
    let id: String
    let walkId: String
    let ownerEmail: String
    let walkerEmail: String
    let status: String
    let createdAt: Date?
    let updatedAt: Date?
}

final class WalkService {
    static let shared = WalkService()

    private let authService: AuthService
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(authService: AuthService = .shared, session: URLSession? = nil) {
        self.authService = authService
        self.session = session ?? WalkService.makeDefaultSession()
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
        decoder.dateDecodingStrategy = .custom(Self.decodeISODate)
        encoder.dateEncodingStrategy = .custom(Self.encodeISODate)
    }

    // MARK: - Public API

    func createWalk(petId: String, district: String, startAt: Date, notes: String?) async throws -> Walk {
        let body = CreateWalkBody(
            petId: petId,
            district: district,
            startAt: Self.iso8601WithFractional.string(from: startAt),
            notes: notes
        )
        let response: WalkEnvelope = try await request(path: "walks", method: "POST", body: encoded(body))
        return response.item
    }

    func myWalks() async throws -> [Walk] {
        let response: WalkListEnvelope = try await request(path: "walks/mine")
        return response.items
    }

    func availableWalks(district: String? = nil) async throws -> [Walk] {
        var query: [URLQueryItem] = []
        if let district, !district.isEmpty {
            query.append(URLQueryItem(name: "district", value: district))
        }
        let response: WalkListEnvelope = try await request(path: "walks/available", queryItems: query)
        return response.items
    }

    func apply(for walkId: String) async throws -> ApplyResponse {
        let response: ApplyEnvelope = try await request(path: "walks/\(walkId)/apply", method: "POST")
        return ApplyResponse(walk: response.walk, chat: response.chat)
    }

    func confirmApplication(walkId: String, applicationId: String) async throws -> Walk {
        let body = ApplicationDecisionBody(applicationId: applicationId)
        let response: WalkEnvelope = try await request(path: "walks/\(walkId)/owner-confirm", method: "POST", body: encoded(body))
        return response.item
    }

    func declineApplication(walkId: String, applicationId: String) async throws -> Walk {
        let body = ApplicationDecisionBody(applicationId: applicationId)
        let response: WalkEnvelope = try await request(path: "walks/\(walkId)/owner-decline", method: "POST", body: encoded(body))
        return response.item
    }

    func cancelWalk(walkId: String) async throws -> Walk {
        let response: WalkEnvelope = try await request(path: "walks/\(walkId)/cancel", method: "POST")
        return response.item
    }

    // MARK: - Internal Networking

    private func request<Response: Decodable>(path: String,
                                              method: String = "GET",
                                              body: Data? = nil,
                                              queryItems: [URLQueryItem]? = nil) async throws -> Response {
        let token = try await requireAccessToken()
        var request = try makeRequest(path: path, method: method, body: body, token: token, queryItems: queryItems)
        do {
            let data = try await send(request: request)
            return try decoder.decode(Response.self, from: data)
        } catch AuthError.unauthorized {
            let refreshed = try await authService.refreshStoredAccessToken()
            request = try makeRequest(path: path, method: method, body: body, token: refreshed, queryItems: queryItems)
            let data = try await send(request: request)
            return try decoder.decode(Response.self, from: data)
        }
    }

    private func send(request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            guard (200..<300).contains(http.statusCode) else {
                let message = String(data: data, encoding: .utf8) ?? "Request failed."
                if http.statusCode == 401 { throw AuthError.unauthorized }
                throw AuthError.server(message: message)
            }
            return data
        } catch {
#if DEBUG
            print("[WalkService] \(request.httpMethod ?? "GET") \(request.url?.absoluteString ?? "") failed: \(error.localizedDescription)")
#endif
            throw error
        }
    }

    private func makeRequest(path: String,
                             method: String,
                             body: Data?,
                             token: String,
                             queryItems: [URLQueryItem]?) throws -> URLRequest {
        var components = URLComponents(url: authService.apiBaseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if let queryItems, !queryItems.isEmpty {
            components?.queryItems = queryItems
        }
        guard let url = components?.url else { throw AuthError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return request
    }

    private func encoded<T: Encodable>(_ body: T) throws -> Data {
        try encoder.encode(body)
    }

    private func requireAccessToken() async throws -> String {
        if let token = authService.cachedAccessToken(), !token.isEmpty {
            return token
        }
        throw AuthError.unauthorized
    }

    private static func makeDefaultSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 30
        configuration.waitsForConnectivity = true
        configuration.allowsConstrainedNetworkAccess = true
        configuration.allowsExpensiveNetworkAccess = true
        return URLSession(configuration: configuration)
    }

    private static let iso8601WithFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static func decodeISODate(from decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        if let date = iso8601WithFractional.date(from: string) ?? iso8601.date(from: string) {
            return date
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO8601 date: \(string)")
    }

    private static func encodeISODate(_ date: Date, encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(iso8601WithFractional.string(from: date))
    }
}

// MARK: - DTOs

private struct WalkEnvelope: Decodable {
    let ok: Bool
    let item: Walk
}

private struct WalkListEnvelope: Decodable {
    let ok: Bool
    let items: [Walk]
}

private struct ApplyEnvelope: Decodable {
    let ok: Bool
    let walk: Walk
    let chat: ChatSummary?
}

private struct CreateWalkBody: Encodable {
    let petId: String
    let district: String
    let startAt: String
    let notes: String?
}

private struct ApplicationDecisionBody: Encodable {
    let applicationId: String
}

struct ApplyResponse {
    let walk: Walk
    let chat: ChatSummary?
}

extension Walk {
    var startDate: Date? { startAt }

    var isUpcoming: Bool {
        guard let startAt else { return status != .canceled }
        return startAt >= Date()
    }

    var isCompleted: Bool {
        guard let startAt else { return false }
        return status == .confirmed && startAt < Date()
    }

    var isOpenForApplications: Bool {
        switch status {
        case .open: return true
        case .pendingOwner: return walkerEmail == nil
        default: return false
        }
    }

    func hasActiveApplication(for email: String?) -> Bool {
        guard let application = application(for: email) else { return false }
        switch application.status {
        case .pendingOwner, .accepted:
            return true
        case .declined, .canceled:
            return false
        }
    }
}
