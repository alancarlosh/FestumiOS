import Foundation

final class APIClient {
    static let shared = APIClient()

    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private let tokenProvider: () -> String?

    init(
        baseURL: URL = AppEnvironment.apiBaseURL,
        session: URLSession = .shared,
        tokenProvider: @escaping () -> String? = { KeychainStore.standard.readString(account: "accessToken") }
    ) {
        self.baseURL = baseURL
        self.session = session
        self.tokenProvider = tokenProvider

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    func get<Response: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> Response {
        try await request(path, method: "GET", query: query, body: Optional<String>.none)
    }

    func post<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        try await request(path, method: "POST", body: body)
    }

    func getJSON(_ path: String, query: [URLQueryItem] = []) async throws -> Any {
        guard let payload = try await requestJSON(path, method: "GET", query: query, body: Optional<String>.none) else {
            throw APIError.invalidResponse
        }
        return payload
    }

    func postJSON<Body: Encodable>(_ path: String, body: Body) async throws -> Any? {
        try await requestJSON(path, method: "POST", body: body)
    }

    func patchJSON<Body: Encodable>(_ path: String, body: Body) async throws -> Any? {
        try await requestJSON(path, method: "PATCH", body: body)
    }

    func putJSON<Body: Encodable>(_ path: String, body: Body) async throws -> Any? {
        try await requestJSON(path, method: "PUT", body: body)
    }

    func deleteJSON(_ path: String) async throws -> Any? {
        try await requestJSON(path, method: "DELETE", body: Optional<String>.none)
    }

    func deleteJSON<Body: Encodable>(_ path: String, body: Body) async throws -> Any? {
        try await requestJSON(path, method: "DELETE", body: body)
    }

    func uploadMultipart(
        _ path: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        fields: [String: String] = [:]
    ) async throws -> Any? {
        let boundary = "Boundary-\(UUID().uuidString)"
        guard let url = URL(string: baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + path) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = tokenProvider(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = Self.multipartBody(
            boundary: boundary,
            fileData: fileData,
            fileName: fileName,
            mimeType: mimeType,
            fields: fields
        )

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            if httpResponse.statusCode == 401 {
                throw APIError.unauthorized
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw APIError.server(statusCode: httpResponse.statusCode, message: Self.extractMessage(from: data))
            }
            guard !data.isEmpty else { return nil }
            return try JSONSerialization.jsonObject(with: data)
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.transport(error)
        }
    }

    func patch<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        try await request(path, method: "PATCH", body: body)
    }

    func delete<Body: Encodable, Response: Decodable>(_ path: String, body: Body? = nil) async throws -> Response {
        try await request(path, method: "DELETE", body: body)
    }

    private static func multipartBody(
        boundary: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        fields: [String: String]
    ) -> Data {
        var data = Data()
        let lineBreak = "\r\n"

        for (key, value) in fields {
            data.append("--\(boundary)\(lineBreak)".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"\(key)\"\(lineBreak + lineBreak)".data(using: .utf8)!)
            data.append("\(value)\(lineBreak)".data(using: .utf8)!)
        }

        data.append("--\(boundary)\(lineBreak)".data(using: .utf8)!)
        data.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\(lineBreak)".data(using: .utf8)!)
        data.append("Content-Type: \(mimeType)\(lineBreak + lineBreak)".data(using: .utf8)!)
        data.append(fileData)
        data.append(lineBreak.data(using: .utf8)!)
        data.append("--\(boundary)--\(lineBreak)".data(using: .utf8)!)
        return data
    }

    private func requestJSON<Body: Encodable>(
        _ path: String,
        method: String,
        query: [URLQueryItem] = [],
        body: Body?
    ) async throws -> Any? {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = tokenProvider(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try encoder.encode(body)
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            if httpResponse.statusCode == 401 {
                throw APIError.unauthorized
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw APIError.server(statusCode: httpResponse.statusCode, message: Self.extractMessage(from: data))
            }
            guard !data.isEmpty else { return nil }
            return try JSONSerialization.jsonObject(with: data)
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.transport(error)
        }
    }

    private func request<Body: Encodable, Response: Decodable>(
        _ path: String,
        method: String,
        query: [URLQueryItem] = [],
        body: Body?
    ) async throws -> Response {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = tokenProvider(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try encoder.encode(body)
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            if httpResponse.statusCode == 401 {
                throw APIError.unauthorized
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                throw APIError.server(statusCode: httpResponse.statusCode, message: Self.extractMessage(from: data))
            }

            if Response.self == EmptyResponse.self {
                return EmptyResponse() as! Response
            }

            do {
                return try decoder.decode(Response.self, from: data)
            } catch {
                throw APIError.decoding(error)
            }
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.transport(error)
        }
    }

    private static func extractMessage(from data: Data) -> String? {
        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return nil
        }
        return object["message"] as? String ?? object["detail"] as? String
    }
}

struct EmptyResponse: Decodable {
    init() {}
}
