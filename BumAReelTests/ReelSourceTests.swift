import Foundation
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
        #expect(source.injectedCSS.contains("display: none"))
        #expect(source.injectedJS.contains("window.bumAReel"))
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

    @Test(arguments: [
        "https://www.instagram.com/accounts/login/?next=/reels/",
        "https://www.instagram.com/accounts/emailsignup/",
    ])
    func detectsLoggedOut(_ url: String) {
        #expect(ReelSource.instagram.isLoggedOut(url: URL(string: url)!))
    }

    @Test(arguments: [
        "https://www.instagram.com/reels/",
        "https://www.instagram.com/challenge/",
        "https://example.com/accounts/login/",
    ])
    func detectsLoggedIn(_ url: String) {
        #expect(!ReelSource.instagram.isLoggedOut(url: URL(string: url)!))
    }

    @Test(arguments: ReelSource.all)
    func startURLIsOnTheFeed(_ source: ReelSource) {
        #expect(source.isFeed(source.startURL))
        #expect(!source.isFeed(source.loginURL))
    }

    @Test func feedIsOnlyTheSourcesOwnFeedPath() {
        #expect(ReelSource.instagram.isFeed(URL(string: "https://www.instagram.com/reels/abc/")!))
        #expect(!ReelSource.instagram.isFeed(URL(string: "https://example.com/reels/")!))
        #expect(!ReelSource.instagram.isFeed(URL(string: "https://www.instagram.com/explore/")!))
    }

    @Test(arguments: ReelSource.all)
    func loginURLStaysInsideTheSource(_ source: ReelSource) {
        #expect(source.allows(source.loginURL))
        #expect(source.isLoggedOut(url: source.loginURL))
    }

    @Test func instagramLoginReturnsToTheFeed() {
        #expect(ReelSource.instagram.loginURL.query() == "next=/reels/")
    }
}
