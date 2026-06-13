import Foundation

@MainActor
final class AuthSessionStore: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var role: AccountRole?
    @Published var hasCompletedRegistration: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedRegistration, forKey: Keys.hasCompletedRegistration)
        }
    }

    private enum Keys {
        static let hasCompletedRegistration = "hasCompletedRegistration"
        static let role = "accountRole"
        static let accessToken = "accessToken"
    }

    init() {
        hasCompletedRegistration = UserDefaults.standard.bool(forKey: Keys.hasCompletedRegistration)
    }

    func restore() async {
        let token = KeychainStore.standard.readString(account: Keys.accessToken)
        let roleValue = UserDefaults.standard.string(forKey: Keys.role)
        role = roleValue.flatMap(AccountRole.init(rawValue:))
        isAuthenticated = token?.isEmpty == false && role != nil
    }

    func signIn(session: AuthSession) {
        KeychainStore.standard.saveString(session.accessToken, account: Keys.accessToken)
        UserDefaults.standard.set(session.role.rawValue, forKey: Keys.role)
        hasCompletedRegistration = true
        role = session.role
        isAuthenticated = true
    }

    func signOut() {
        KeychainStore.standard.delete(account: Keys.accessToken)
        UserDefaults.standard.removeObject(forKey: Keys.role)
        role = nil
        isAuthenticated = false
    }
}
