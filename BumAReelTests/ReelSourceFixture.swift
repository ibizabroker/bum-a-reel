import Foundation
@testable import Bum_a_Reel

extension ReelSource {
    /// A source on example.com whose feed lives under /feed. Tests override only the fields they care about.
    static func fixture(id: String = "fixture", injectedCSS: String = "") -> ReelSource {
        ReelSource(
            id: id, displayName: id, shortName: id, iconAsset: "SourceInstagram", startURL: URL(string: "https://example.com/feed/")!,
            feedPath: "/feed", logins: [LoginOption(title: "Log in", url: URL(string: "https://example.com/login")!)], userAgent: "", dataStoreID: UUID(),
            injectedCSS: injectedCSS, injectedJS: "", allowedHosts: ["example.com"], sessionCookieName: "session"
        )
    }
}
