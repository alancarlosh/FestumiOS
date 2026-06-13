import Foundation

protocol AuthServicing {
    func login(email: String, password: String) async throws -> AuthSession
    func register(firstName: String, lastName: String, email: String, password: String, role: AccountRole) async throws -> AuthSession
}

final class AuthService: AuthServicing {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func login(email: String, password: String) async throws -> AuthSession {
        let body = LoginRequest(email: email, password: password)
        let response: AuthResponseDTO = try await apiClient.post("/api/v1/auth/login", body: body)
        return response.session
    }

    func register(firstName: String, lastName: String, email: String, password: String, role: AccountRole) async throws -> AuthSession {
        let body = RegistrationRequest(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
            confirmPassword: password,
            role: role.rawValue
        )
        let response: AuthResponseDTO = try await apiClient.post("/api/v1/auth/register", body: body)
        return response.session
    }
}

private struct LoginRequest: Encodable {
    let email: String
    let password: String
}

private struct RegistrationRequest: Encodable {
    let firstName: String
    let lastName: String
    let email: String
    let password: String
    let confirmPassword: String
    let role: String
}
