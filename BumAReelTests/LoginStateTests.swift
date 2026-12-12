import Foundation
import Testing
@testable import Bum_a_Reel

struct LoginStateTests {
    private let now = Date.now

    private func cookie(
        _ name: String,
        value: String = "abc",
        domain: String = ".instagram.com",
        expires: TimeInterval? = 3600
    ) -> HTTPCookie {
        var properties: [HTTPCookiePropertyKey: Any] = [
            .name: name, .value: value, .domain: domain, .path: "/",
        ]
        if let expires { properties[.expires] = now.addingTimeInterval(expires) }
        return HTTPCookie(properties: properties)!
    }

    @Test func sessionCookieMeansLoggedIn() {
        let cookies = [cookie("csrftoken"), cookie("sessionid")]
        #expect(ReelSource.instagram.loginState(cookies: cookies, now: now) == .loggedIn)
    }

    @Test func browserSessionCookieMeansLoggedIn() {
        let cookies = [cookie("sessionid", domain: "www.instagram.com", expires: nil)]
        #expect(ReelSource.instagram.loginState(cookies: cookies, now: now) == .loggedIn)
    }

    @Test func anonymousCookiesMeanLoggedOut() {
        let cookies = [cookie("csrftoken"), cookie("mid"), cookie("ig_did")]
        #expect(ReelSource.instagram.loginState(cookies: cookies, now: now) == .loggedOut)
    }

    @Test(arguments: [
        (value: "", domain: ".instagram.com", expires: 3600.0),
        (value: "abc", domain: ".instagram.com", expires: -1.0),
        (value: "abc", domain: ".example.com", expires: 3600.0),
    ])
    func unusableSessionCookieMeansLoggedOut(value: String, domain: String, expires: Double) {
        let cookies = [cookie("sessionid", value: value, domain: domain, expires: expires)]
        #expect(ReelSource.instagram.loginState(cookies: cookies, now: now) == .loggedOut)
    }
}
