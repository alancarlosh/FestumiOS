import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let loginUseCase: LoginUseCase

    init(loginUseCase: LoginUseCase = LoginUseCase(repository: AuthService())) {
        self.loginUseCase = loginUseCase
    }

    func submit(sessionStore: AuthSessionStore) async {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !password.isEmpty else {
            errorMessage = L10n.Error.loginMissingFields
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let session = try await loginUseCase.execute(email: email, password: password)
            sessionStore.signIn(session: session)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.loginFailed
        }
    }
}
