import Foundation

@MainActor
final class RegistrationViewModel: ObservableObject {
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let registerAccountUseCase: RegisterAccountUseCase

    init(registerAccountUseCase: RegisterAccountUseCase = RegisterAccountUseCase(repository: AuthService())) {
        self.registerAccountUseCase = registerAccountUseCase
    }

    func submit(role: AccountRole, sessionStore: AuthSessionStore) async {
        guard !firstName.isEmpty, !lastName.isEmpty, !email.isEmpty, !password.isEmpty else {
            errorMessage = L10n.Error.registrationMissingFields
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let session = try await registerAccountUseCase.execute(
                firstName: firstName,
                lastName: lastName,
                email: email,
                password: password,
                role: role
            )
            sessionStore.signIn(session: session)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.registrationFailed
        }
    }
}
