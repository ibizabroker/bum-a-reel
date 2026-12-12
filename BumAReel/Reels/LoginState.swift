import Foundation

enum LoginState: Hashable, Sendable {
    case unknown
    case loggedIn
    case loggedOut
}

extension ReelSource {
    func loginState(cookies: [HTTPCookie], now: Date = .now) -> LoginState {
        let hasSession = cookies.contains { cookie in
            cookie.name == sessionCookieName
                && !cookie.value.isEmpty
                && allows(host: String(cookie.domain.trimmingPrefix(".")))
                && (cookie.expiresDate.map { $0 > now } ?? true)
        }
        return hasSession ? .loggedIn : .loggedOut
    }
}
