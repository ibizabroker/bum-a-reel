import Foundation
import Testing
import WebKit
@testable import Bum_a_Reel

@MainActor
struct ReelControllerTests {
    private func waitFor(_ state: LoginState, on controller: ReelController) async throws {
        for _ in 0..<100 where controller.loginState != state {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.loginState == state)
    }

    @Test func followsSessionCookieInTheDataStore() async throws {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        let controller = ReelController(source: .instagram)

        controller.attach(webView)
        try await waitFor(.loggedOut, on: controller)

        let session = HTTPCookie(properties: [
            .name: "sessionid", .value: "abc", .domain: ".instagram.com", .path: "/",
        ])!
        await configuration.websiteDataStore.httpCookieStore.setCookie(session)
        try await waitFor(.loggedIn, on: controller)

        await configuration.websiteDataStore.httpCookieStore.deleteCookie(session)
        try await waitFor(.loggedOut, on: controller)
    }
}
