import Foundation

struct AuthSession {
    let accessToken: String
    let role: AccountRole
    let displayName: String?
}
