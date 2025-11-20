import Foundation

struct AuthSession {
    let token: String
    let refreshToken: String
    let user: AuthUser
}

struct AuthUser: Codable {
    var id: String?
    var email: String
    var name: String?
    var surname: String?
    var phone: String?
    var role: UserRole
    var createdAt: String?
}

struct RegisterPayload: Encodable {
    var email: String
    var password: String
    var phone: String
    var name: String
    var surname: String
    var role: UserRole
}

enum AuthMode: String {
    case login, register
}

enum AuthError: LocalizedError {
    case invalidResponse
    case unauthorized
    case server(message: String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Unexpected server response."
        case .unauthorized: return "Session expired. Please log in again."
        case .server(let message): return message
        }
    }
}

final class AuthService {
    static let shared = AuthService()

    private let baseURL: URL
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    private let tokenKey = "authToken"
    private let refreshTokenKey = "authRefreshToken"
    private let userEmailKey = "authUserEmail"
    private var cachedUser: AuthUser?

    init(session: URLSession = .shared) {
        let configuredBase = ProcessInfo.processInfo.environment["API_BASE_URL"]
        let fallback = Self.defaultBaseURL
        self.baseURL = URL(string: configuredBase ?? fallback)!
        self.session = session
        log("Using API base: \(baseURL.absoluteString)")
    }

    func authenticate(email: String, password: String) async throws -> AuthSession {
        log("authenticate email=\(email)")
        let tokenResponse = try await login(email: email, password: password)
        let profile = try await resolveUser(from: tokenResponse)
        cache(user: profile)
        let refresh = try store(session: tokenResponse)
        log("authenticate success role=\(profile.role.rawValue)")
        return AuthSession(token: tokenResponse.token,
                           refreshToken: refresh,
                           user: profile)
    }

    func register(payload: RegisterPayload) async throws -> AuthSession {
        log("register email=\(payload.email) role=\(payload.role.rawValue)")
        let tokenResponse = try await performRegister(payload: payload)
        let profile = try await resolveUser(from: tokenResponse)
        cache(user: profile)
        let refresh = try store(session: tokenResponse)
        log("register success role=\(profile.role.rawValue)")
        return AuthSession(token: tokenResponse.token,
                           refreshToken: refresh,
                           user: profile)
    }

    func restoreSession() async -> AuthUser? {
        guard let token = storedToken else { return nil }
        do {
            let profile = try await profile(token: token)
            cache(user: profile)
            return profile
        } catch AuthError.unauthorized {
            guard let refresh = storedRefreshToken else { return nil }
            do {
                log("Refreshing access token")
                let refreshed = try await refreshAccessToken(refreshToken: refresh)
                try store(session: refreshed)
                let profile = try await resolveUser(from: refreshed)
                cache(user: profile)
                return profile
            } catch {
                log("Refresh failed \(error.localizedDescription)")
                return nil
            }
        } catch {
            return nil
        }
    }

    func logout() {
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: refreshTokenKey)
        UserDefaults.standard.removeObject(forKey: userEmailKey)
        cachedUser = nil
    }

    // MARK: - Networking

    private func login(email: String, password: String) async throws -> TokenResponse {
        let body = LoginPayload(email: email, password: password)
        let request = try makeRequest(path: "auth/login", method: "POST", body: body)
        return try await send(request, decoding: TokenResponse.self)
    }

    private func performRegister(payload: RegisterPayload) async throws -> TokenResponse {
        let body = RegisterBody(from: payload)
        let request = try makeRequest(path: "auth/register", method: "POST", body: body)
        return try await send(request, decoding: TokenResponse.self)
    }

    private func profile(token: String) async throws -> AuthUser {
        var request = try makeRequest(path: "auth/me")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let response = try await send(request, decoding: UserEnvelope.self)
        return response.user
    }

    private func refreshAccessToken(refreshToken: String) async throws -> TokenResponse {
        var request = try makeRequest(path: "auth/refresh", method: "POST")
        request.setValue("Bearer \(refreshToken)", forHTTPHeaderField: "Authorization")
        return try await send(request, decoding: TokenResponse.self)
    }

    private func makeRequest(path: String, method: String = "GET") throws -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    private func makeRequest<T: Encodable>(path: String, method: String = "GET", body: T) throws -> URLRequest {
        var request = try makeRequest(path: path, method: method)
        request.httpBody = try encoder.encode(body)
        return request
    }

    private func send<T: Decodable>(_ request: URLRequest, decoding: T.Type) async throws -> T {
        log("AuthService.send \(request.httpMethod ?? "GET") \(request.url?.absoluteString ?? "")")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "Request failed."
            log("AuthService.send error status=\(http.statusCode) body=\(message)")
            if http.statusCode == 401 {
                throw AuthError.unauthorized
            }
            throw AuthError.server(message: message)
        }
        log("AuthService.send success status=\(http.statusCode)")
        return try decoder.decode(T.self, from: data)
    }

    private func store(token: String) {
        UserDefaults.standard.set(token, forKey: tokenKey)
    }

    private func store(session: TokenResponse) throws -> String {
        guard let refresh = session.refreshToken else { throw AuthError.invalidResponse }
        store(token: session.token)
        UserDefaults.standard.set(refresh, forKey: refreshTokenKey)
        return refresh
    }

    private var storedToken: String? {
        UserDefaults.standard.string(forKey: tokenKey)
    }

    private var storedRefreshToken: String? {
        UserDefaults.standard.string(forKey: refreshTokenKey)
    }

    private func resolveUser(from response: TokenResponse) async throws -> AuthUser {
        if let user = response.user {
            return user
        }
        return try await profile(token: response.token)
    }

    private func cache(user: AuthUser) {
        cachedUser = user
        UserDefaults.standard.set(user.email, forKey: userEmailKey)
    }

    var apiBaseURL: URL { baseURL }

    func cachedAccessToken() -> String? { storedToken }
    func cachedUserEmail() -> String? {
        if let cachedUser { return cachedUser.email }
        return UserDefaults.standard.string(forKey: userEmailKey)
    }

    func refreshStoredAccessToken() async throws -> String {
        guard let refresh = storedRefreshToken else { throw AuthError.unauthorized }
        let refreshed = try await refreshAccessToken(refreshToken: refresh)
        try store(session: refreshed)
        return refreshed.token
    }

    private func log(_ message: String) {
#if DEBUG
        print("[AuthService] \(message)")
#endif
    }
}

private extension AuthService {
    static var defaultBaseURL: String {
#if targetEnvironment(simulator)
        return "http://127.0.0.1:5000/api"
#else
        return "https://dogwalk-flask-lqo9m.ondigitalocean.app/api"
#endif
    }
}

// MARK: - DTOs

private struct LoginPayload: Encodable {
    var email: String
    var password: String
}

private struct RegisterBody: Encodable {
    var email: String
    var password: String
    var phone: String
    var name: String
    var surname: String
    var role: String

    init(from payload: RegisterPayload) {
        self.email = payload.email
        self.password = payload.password
        self.phone = payload.phone
        self.name = payload.name
        self.surname = payload.surname
        self.role = payload.role.rawValue
    }
}

private struct TokenResponse: Decodable {
    var ok: Bool?
    var token: String
    var refreshToken: String?
    var user: AuthUser?

    private enum CodingKeys: String, CodingKey {
        case ok
        case token
        case accessToken
        case access
        case refreshToken
        case refresh
        case user
    }

    init(ok: Bool? = nil, token: String, refreshToken: String? = nil, user: AuthUser? = nil) {
        self.ok = ok
        self.token = token
        self.refreshToken = refreshToken
        self.user = user
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ok = try container.decodeIfPresent(Bool.self, forKey: .ok)
        let tokenValue = try container.decodeIfPresent(String.self, forKey: .token)
            ?? container.decodeIfPresent(String.self, forKey: .accessToken)
            ?? container.decodeIfPresent(String.self, forKey: .access)
        guard let tokenValue else {
            throw DecodingError.keyNotFound(CodingKeys.token,
                                            .init(codingPath: decoder.codingPath,
                                                  debugDescription: "Missing access token field"))
        }
        token = tokenValue
        refreshToken = try container.decodeIfPresent(String.self, forKey: .refreshToken)
            ?? container.decodeIfPresent(String.self, forKey: .refresh)
        user = try container.decodeIfPresent(AuthUser.self, forKey: .user)
    }
}

private struct UserEnvelope: Decodable {
    var ok: Bool?
    var user: AuthUser
}
