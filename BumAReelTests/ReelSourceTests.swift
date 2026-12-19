import Foundation
import WebKit
import Testing
@testable import Bum_a_Reel

struct ReelSourceTests {
    @Test func registryIDsAndDataStoresAreUnique() {
        #expect(Set(ReelSource.all.map(\.id)).count == ReelSource.all.count)
        #expect(Set(ReelSource.all.map(\.dataStoreID)).count == ReelSource.all.count)
    }

    @Test func instagramDataStoreIDIsStable() {
        #expect(ReelSource.instagram.dataStoreID.uuidString == "6B0F3C1E-5A4D-4E7B-9C2A-1D8E7F3A4B01")
    }

    @Test(arguments: ReelSource.all)
    func feedScriptsAreBundled(_ source: ReelSource) {
        #expect(source.pageScripts().joined().contains("window.bumAReel"))
    }

    @Test func instagramHidesItsChrome() {
        #expect(ReelSource.instagram.injectedCSS.contains("display: none"))
    }

    @Test(arguments: [
        "https://www.instagram.com/reels/",
        "https://instagram.com/accounts/login/",
        "https://help.instagram.com/",
    ])
    func allowsOwnHosts(_ url: String) {
        #expect(ReelSource.instagram.allows(URL(string: url)!))
    }

    @Test(arguments: [
        "https://example.com/",
        "https://evilinstagram.com/reels/",
        "https://instagram.com.evil.test/",
        "mailto:someone@instagram.com",
    ])
    func rejectsForeignHosts(_ url: String) {
        #expect(!ReelSource.instagram.allows(URL(string: url)!))
    }

    @Test(arguments: ReelSource.all)
    func startURLIsOnTheFeed(_ source: ReelSource) {
        #expect(source.isFeed(source.startURL))
        #expect(source.logins.allSatisfy { !source.isFeed($0.url) })
    }

    @Test func feedIsOnlyTheSourcesOwnFeedPath() {
        #expect(ReelSource.instagram.isFeed(URL(string: "https://www.instagram.com/reels/abc/")!))
        #expect(!ReelSource.instagram.isFeed(URL(string: "https://example.com/reels/")!))
        #expect(!ReelSource.instagram.isFeed(URL(string: "https://www.instagram.com/explore/")!))
    }

    @Test(arguments: ReelSource.all)
    func offersAtLeastOneLoginInsideTheSource(_ source: ReelSource) {
        #expect(!source.logins.isEmpty)
        #expect(source.logins.allSatisfy { source.allows($0.url) })
    }

    @Test func instagramHasOneLoginThatReturnsToTheFeed() {
        #expect(ReelSource.instagram.logins.map { $0.url.query() } == ["next=/reels/"])
    }
}

@MainActor
struct StyleScriptTests {
    @Test func injectsCSSVerbatimWhateverItContains() async throws {
        let css = "a::after { content: \"${1 + 1} `tick` \\\\ \\n\" }"
        let source = ReelSource.fixture(injectedCSS: css)
        let webView = WKWebView()
        let injected = try await webView.evaluateJavaScript(source.styleScript + "; document.querySelector('style').textContent")
        #expect(injected as? String == css)
    }
}
