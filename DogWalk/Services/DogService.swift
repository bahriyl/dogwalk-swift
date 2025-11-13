import Foundation

final class DogService {
    static let shared = DogService()

    private let authService: AuthService
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(authService: AuthService = .shared, session: URLSession? = nil) {
        self.authService = authService
        if let session {
            self.session = session
        } else {
            self.session = DogService.makeDefaultSession()
        }
    }

    func fetchDogs() async throws -> [DogProfile] {
        let response: DogListEnvelope = try await request(path: "dogs")
        return response.items
    }

    func createDog(payload: DogPayload) async throws -> DogProfile {
        let response: DogItemEnvelope = try await request(path: "dogs", method: "POST", body: try encodedBody(payload))
        return response.item
    }

    func updateDog(id: String, payload: DogPayload) async throws -> DogProfile {
        let response: DogItemEnvelope = try await request(path: "dogs/\(id)", method: "PATCH", body: try encodedBody(payload))
        return response.item
    }

    func deleteDog(id: String) async throws {
        let _: EmptyEnvelope = try await request(path: "dogs/\(id)", method: "DELETE")
    }

    // MARK: - Internal helpers

    private func request<Response: Decodable>(path: String, method: String = "GET", body: Data? = nil) async throws -> Response {
        let data = try await send(path: path, method: method, body: body, retryOnUnauthorized: true)
        return try decoder.decode(Response.self, from: data)
    }

    private func send(path: String, method: String, body: Data?, retryOnUnauthorized: Bool) async throws -> Data {
        let token = try await requireAccessToken()
        var request = makeRequest(path: path, method: method, body: body, token: token)
        do {
            return try await data(for: request)
        } catch AuthError.unauthorized {
            guard retryOnUnauthorized else { throw AuthError.unauthorized }
            let refreshed = try await authService.refreshStoredAccessToken()
            request = makeRequest(path: path, method: method, body: body, token: refreshed)
            return try await data(for: request)
        }
    }

    private func makeRequest(path: String, method: String, body: Data?, token: String) -> URLRequest {
        let url = authService.apiBaseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("no-cache", forHTTPHeaderField: "Pragma")
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = body
        return request
    }

    private func data(for request: URLRequest, attempt: Int = 1) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            if http.statusCode == 401 {
                throw AuthError.unauthorized
            }
            guard (200..<300).contains(http.statusCode) else {
                let message = String(data: data, encoding: .utf8) ?? "Request failed."
                throw AuthError.server(message: message)
            }
            return data
        } catch {
#if DEBUG
            let method = request.httpMethod ?? "GET"
            let urlDescription = request.url?.absoluteString ?? "<unknown>"
            print("[DogService] \(method) \(urlDescription) failed: \(error.localizedDescription)")
#endif
            if let urlError = error as? URLError,
               urlError.code == .cancelled,
               attempt == 1,
               !Task.isCancelled {
                // Retry once for transient cancellations that sometimes happen during pull-to-refresh
                try await Task.sleep(nanoseconds: 150_000_000)
                return try await data(for: request, attempt: attempt + 1)
            }
            throw error
        }
    }

    private func requireAccessToken() async throws -> String {
        if let token = authService.cachedAccessToken(), !token.isEmpty {
            return token
        }
        throw AuthError.unauthorized
    }

    private func encodedBody<T: Encodable>(_ body: T?) throws -> Data? {
        guard let body else { return nil }
        return try encoder.encode(body)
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
}

// MARK: - Envelopes

private struct DogListEnvelope: Decodable {
    var ok: Bool?
    var items: [DogProfile]
}

private struct DogItemEnvelope: Decodable {
    var ok: Bool?
    var item: DogProfile
}

private struct EmptyEnvelope: Decodable {
    var ok: Bool?
}
