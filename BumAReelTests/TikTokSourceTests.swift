import Foundation
import Testing
@testable import Bum_a_Reel

struct TikTokSourceTests {
    private let tiktok = ReelSource.tiktok

    @Test func asksForTheDesktopSiteAndInstagramForTheMobileOne() {
        #expect(tiktok.userAgent == ReelSource.macSafariUserAgent)
        #expect(tiktok.userAgent.contains("Macintosh") && !tiktok.userAgent.contains("Mobile"))
        #expect(ReelSource.instagram.userAgent == ReelSource.iPhoneSafariUserAgent)
    }

    @Test func dataStoreIDIsStableAndItsOwn() {
        #expect(tiktok.dataStoreID.uuidString == "0FCCCB8C-AFCF-4BF4-B6B7-BF4C85FEC342")
        #expect(tiktok.dataStoreID != ReelSource.instagram.dataStoreID)
    }

    @Test func feedIsTheForYouPageOnly() {
        #expect(tiktok.isFeed(tiktok.startURL))
        #expect(tiktok.isFeed(URL(string: "https://www.tiktok.com/foryou?lang=en")!))
        #expect(tiktok.logins.allSatisfy { !tiktok.isFeed($0.url) })
        #expect(!tiktok.isFeed(URL(string: "https://www.tiktok.com/@someone")!))
        #expect(!tiktok.isFeed(URL(string: "https://www.instagram.com/foryou")!))
    }

    @Test func offersPhoneOrEmailFirstAndTheQRCodeSecond() {
        #expect(tiktok.logins.map(\.url.path) == ["/login/phone-or-email", "/login/qrcode"])
        #expect(tiktok.logins.map(\.title) == ["Phone, email or username", "QR code (TikTok app)"])
    }

    @Test func everyLoginReturnsToTheFeed() throws {
        for login in tiktok.logins {
            let query = try #require(URLComponents(url: login.url, resolvingAgainstBaseURL: false)?.queryItems)
            let redirect = try #require(query.first { $0.name == "redirect_url" }?.value.flatMap(URL.init(string:)))
            #expect(tiktok.isFeed(redirect))
        }
    }

    @Test(arguments: ["https://www.tiktok.com/login/phone-or-email", "https://www.tiktok.com/login/qrcode", "https://tiktok.com/foryou"])
    func loadsTikTokPagesInThePanel(_ url: String) {
        #expect(tiktok.navigationDecision(for: URL(string: url)!, inMainFrame: true) == .allow)
    }

    /// Google, Facebook and Apple log in through popups that report back to their opener, which the panel can't keep.
    @Test(arguments: [
        "https://accounts.google.com/o/oauth2/v2/auth",
        "https://m.facebook.com/v18.0/dialog/oauth",
        "https://appleid.apple.com/auth/authorize",
        "https://app-va.tiktokv.com/redirect",
        "https://eviltiktok.com/foryou",
    ])
    func opensOtherSitesInTheBrowser(_ url: String) {
        #expect(tiktok.navigationDecision(for: URL(string: url)!, inMainFrame: true) == .openExternally)
    }

    private func cookie(_ name: String, domain: String = ".tiktok.com") -> HTTPCookie {
        HTTPCookie(properties: [.name: name, .value: "abc", .domain: domain, .path: "/", .expires: Date.now.addingTimeInterval(3600)])!
    }

    @Test func sessionCookieMeansLoggedIn() {
        #expect(tiktok.loginState(cookies: [cookie("ttwid"), cookie("sessionid")]) == .loggedIn)
    }

    @Test func cookiesOfALoggedOutVisitMeanLoggedOut() {
        let cookies = ["msToken", "ttwid", "tt_csrf_token", "tt_chain_token", "s_v_web_id"].map { cookie($0) }
        #expect(tiktok.loginState(cookies: cookies) == .loggedOut)
        #expect(tiktok.loginState(cookies: [cookie("sessionid", domain: ".instagram.com")]) == .loggedOut)
    }
}
