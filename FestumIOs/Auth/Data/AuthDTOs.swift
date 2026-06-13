import Foundation

struct AuthResponseDTO: Decodable {
    struct User: Decodable {
        let role: AccountRole
        let firstName: String?
        let lastName: String?
        let name: String?
    }

    let accessToken: String
    let user: User

    var session: AuthSession {
        let fullName = [user.firstName, user.lastName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return AuthSession(
            accessToken: accessToken,
            role: user.role,
            displayName: fullName.isEmpty ? user.name : fullName
        )
    }
}
