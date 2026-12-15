import Foundation
import Testing
@testable import Bum_a_Reel

struct YouTubeSourceTests {
    private let youtube = ReelSource.youtube

    @Test func asksForTheMobileSite() {
        #expect(youtube.userAgent == ReelSource.iPhoneSafariUserAgent)
        #expect(youtube.startURL.absoluteString == "https://m.youtube.com/shorts")
    }

    @Test func dataStoreIDIsStableAndItsOwn() {
        #expect(youtube.dataStoreID.uuidString == "593808AD-61F7-47A5-8D7B-7542E633C7AF")
        #expect(youtube.dataStoreID != ReelSource.instagram.dataStoreID)
        #expect(youtube.dataStoreID != ReelSource.tiktok.dataStoreID)
    }

    @Test(arguments: ["https://m.youtube.com/shorts", "https://m.youtube.com/shorts/abc123?ra=m"])
    func shortsPagesAreTheFeed(_ url: String) {
        #expect(youtube.isFeed(URL(string: url)!))
    }

    @Test(arguments: [
        "https://m.youtube.com/@someone/shorts",
        "https://consent.youtube.com/m?continue=x",
        "https://m.youtube.com/",
        "https://www.instagram.com/shorts",
    ])
    func otherPagesAreNotTheFeed(_ url: String) {
        #expect(!youtube.isFeed(URL(string: url)!))
    }

    @Test func offersOneGoogleLoginThatReturnsToTheFeed() throws {
        let login = try #require(youtube.logins.first)
        #expect(youtube.logins.count == 1)
        #expect(login.title == "Log in with Google")
        #expect(login.url.host() == "accounts.google.com")
        #expect(!youtube.isFeed(login.url))

        let query = try #require(URLComponents(url: login.url, resolvingAgainstBaseURL: false)?.queryItems)
        let signin = try #require(query.first { $0.name == "continue" }?.value.flatMap(URL.init(string:)))
        let signinQuery = try #require(URLComponents(url: signin, resolvingAgainstBaseURL: false)?.queryItems)
        let next = try #require(signinQuery.first { $0.name == "next" }?.value.flatMap(URL.init(string:)))
        #expect(youtube.isFeed(next))
    }

    @Test(arguments: [
        "https://m.youtube.com/shorts",
        "https://accounts.google.com/v3/signin/identifier",
        "https://accounts.youtube.com/accounts/SetSID",
        "https://consent.youtube.com/m",
    ])
    func loadsGoogleAndYouTubePagesInThePanel(_ url: String) {
        #expect(youtube.navigationDecision(for: URL(string: url)!, inMainFrame: true) == .allow)
    }

    @Test(arguments: ["https://evilyoutube.com/shorts", "https://youtube.com.evil.test/shorts"])
    func opensLookalikeSitesInTheBrowser(_ url: String) {
        #expect(youtube.navigationDecision(for: URL(string: url)!, inMainFrame: true) == .openExternally)
    }

    private func cookie(_ name: String, domain: String) -> HTTPCookie {
        HTTPCookie(properties: [.name: name, .value: "abc", .domain: domain, .path: "/", .expires: Date.now.addingTimeInterval(3600)])!
    }

    @Test func loginInfoOnYouTubeMeansLoggedIn() {
        #expect(youtube.loginState(cookies: [cookie("YSC", domain: ".youtube.com"), cookie("LOGIN_INFO", domain: ".youtube.com")]) == .loggedIn)
    }

    @Test func cookiesOfALoggedOutVisitMeanLoggedOut() {
        let cookies = ["CONSISTENCY", "GPS", "PREF", "VISITOR_INFO1_LIVE", "VISITOR_PRIVACY_METADATA", "YSC", "__Secure-ROLLOUT_TOKEN", "__Secure-YNID"]
            .map { cookie($0, domain: ".youtube.com") }
            + ["NID", "OTZ"].map { cookie($0, domain: ".google.com") }
        #expect(youtube.loginState(cookies: cookies) == .loggedOut)
        #expect(youtube.loginState(cookies: [cookie("LOGIN_INFO", domain: ".instagram.com")]) == .loggedOut)
    }

    /// Google sets these during the password step. Treating them as a login would load the feed before YouTube's own sign-in hop.
    @Test(arguments: ["SAPISID", "__Secure-3PSID"])
    func googleSessionCookiesAloneMeanLoggedOut(_ name: String) {
        #expect(youtube.loginState(cookies: [cookie(name, domain: ".google.com")]) == .loggedOut)
    }

    @MainActor @Test func commandThreeSelectsYouTube() {
        let harness = PanelHarness(sources: ReelSource.all)
        harness.controller.toggle(on: PanelHarness.laptop)

        let used = harness.controller.switchSource(characters: "3", modifiers: .command)

        #expect(used)
        #expect(harness.controller.model.selectedSource == .youtube)
        #expect(ReelSource.all.map(\.id) == ["instagram", "tiktok", "youtube"])
    }
}
