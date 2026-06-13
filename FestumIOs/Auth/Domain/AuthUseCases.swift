import Foundation

struct LoginUseCase {
    private let repository: any AuthServicing

    init(repository: any AuthServicing) {
        self.repository = repository
    }

    func execute(email: String, password: String) async throws -> AuthSession {
        try await repository.login(email: email, password: password)
    }
}

struct RegisterAccountUseCase {
    private let repository: any AuthServicing

    init(repository: any AuthServicing) {
        self.repository = repository
    }

    func execute(
        firstName: String,
        lastName: String,
        email: String,
        password: String,
        role: AccountRole
    ) async throws -> AuthSession {
        try await repository.register(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
            role: role
        )
    }
}
