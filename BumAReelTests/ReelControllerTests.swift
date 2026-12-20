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

    // WebKit before macOS 27 never fires the cookie observer for a cookie set or deleted through the store.
    // ReelController re-reads the cookie on page load instead, and two other tests cover that fallback.
    @Test(.enabled(if: ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)),
                   "WebKit only fires the cookie observer from macOS 27"))
    func followsSessionCookieInTheDataStore() async throws {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        let controller = ReelController(source: .instagram)

        controller.attach(webView)
        try await waitFor(.loggedOut, on: controller)

        await configuration.websiteDataStore.httpCookieStore.setCookie(session)
        try await waitFor(.loggedIn, on: controller)

        await configuration.websiteDataStore.httpCookieStore.deleteCookie(session)
        try await waitFor(.loggedOut, on: controller)
    }

    private let session = HTTPCookie(properties: [
        .name: "sessionid", .value: "abc", .domain: ".instagram.com", .path: "/",
    ])!

    /// A logged out controller whose data store, like WebKit on macOS 26, never reports cookie changes.
    private func silentCookieStore() async throws -> (WKWebView, ReelController) {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        let controller = ReelController(source: .instagram)
        controller.attach(webView)
        try await waitFor(.loggedOut, on: controller)
        configuration.websiteDataStore.httpCookieStore.remove(controller)
        return (webView, controller)
    }

    @Test func readsSessionCookieWhenAPageFinishesLoading() async throws {
        let (webView, controller) = try await silentCookieStore()
        let coordinator = ReelWebView.Coordinator(controller: controller)
        await webView.configuration.websiteDataStore.httpCookieStore.setCookie(session)
        try await Task.sleep(for: .milliseconds(300))
        #expect(controller.loginState == .loggedOut)

        coordinator.webView(webView, didFinish: nil)
        try await waitFor(.loggedIn, on: controller)
    }

    @Test func readsSessionCookieWhenThePageChangesItsURLInScript() async throws {
        let (webView, controller) = try await silentCookieStore()
        webView.loadHTMLString("<p>login</p>", baseURL: URL(string: "https://www.instagram.com/accounts/login/")!)
        for _ in 0..<100 where try await webView.evaluateJavaScript("document.readyState") as? String != "complete" {
            try await Task.sleep(for: .milliseconds(20))
        }
        try await Task.sleep(for: .milliseconds(300))
        await webView.configuration.websiteDataStore.httpCookieStore.setCookie(session)
        try await Task.sleep(for: .milliseconds(300))
        #expect(controller.loginState == .loggedOut)

        _ = try await webView.evaluateJavaScript("history.pushState(null, '', '/accounts/onetap/')")
        try await waitFor(.loggedIn, on: controller)
    }
}

@MainActor
struct ReelControllerWithoutWebViewTests {
    /// Only the controller holds the store, as with a source whose panel never loaded.
    private func controller(withSessionCookie: Bool) async -> ReelController {
        let store = WKWebsiteDataStore.nonPersistent()
        if withSessionCookie {
            await store.httpCookieStore.setCookie(HTTPCookie(properties: [
                .name: "LOGIN_INFO", .value: "abc", .domain: ".youtube.com", .path: "/",
            ])!)
        }
        return ReelController(source: .youtube, dataStore: store)
    }

    @Test(arguments: [(cookie: true, state: LoginState.loggedIn), (cookie: false, state: .loggedOut)])
    func readsLoginStateFromTheSourceDataStore(cookie: Bool, state: LoginState) async throws {
        let controller = await controller(withSessionCookie: cookie)

        controller.refreshLoginState()
        for _ in 0..<100 where controller.loginState != state {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.loginState == state)
    }
}
