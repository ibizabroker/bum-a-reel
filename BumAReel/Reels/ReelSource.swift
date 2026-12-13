import Foundation

struct ReelSource: Identifiable, Hashable, Sendable {
    let id: String
    let displayName: String
    let iconSystemName: String
    let startURL: URL
    /// Path prefix of the feed pages, as opposed to login and other pages of the site.
    let feedPath: String
    let loginURL: URL
    let userAgent: String
    let dataStoreID: UUID
    let injectedCSS: String
    let injectedJS: String
    let allowedHosts: Set<String>
    let sessionCookieName: String

    func allows(_ url: URL) -> Bool {
        guard let host = url.host() else { return false }
        return allows(host: host)
    }

    func isFeed(_ url: URL) -> Bool {
        allows(url) && url.path().hasPrefix(feedPath)
    }

    func allows(host: String) -> Bool {
        let host = host.lowercased()
        return allowedHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}

extension ReelSource {
    // Safari froze the OS token at 18.x from iOS 26 on. Only the Version token tracks the release.
    static let iPhoneSafariUserAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 "
        + "(KHTML, like Gecko) Version/27.2 Mobile/15E148 Safari/604.1"

    static let instagram = ReelSource(
        id: "instagram",
        displayName: "Instagram Reels",
        iconSystemName: "film.stack",
        startURL: URL(string: "https://www.instagram.com/reels/")!,
        feedPath: "/reels",
        loginURL: URL(string: "https://www.instagram.com/accounts/login/?next=/reels/")!,
        userAgent: iPhoneSafariUserAgent,
        dataStoreID: UUID(uuidString: "6B0F3C1E-5A4D-4E7B-9C2A-1D8E7F3A4B01")!,
        injectedCSS: bundledText("instagram", "css"),
        injectedJS: bundledText("instagram", "js"),
        allowedHosts: ["instagram.com"],
        sessionCookieName: "sessionid"
    )

    static let tiktok = ReelSource(
        id: "tiktok",
        displayName: "TikTok",
        iconSystemName: "play.square.stack",
        startURL: URL(string: "https://www.tiktok.com/foryou")!,
        feedPath: "/foryou",
        // The QR code page works under the iPhone user agent. TikTok sends the finished login to redirect_url.
        loginURL: URL(string: "https://www.tiktok.com/login/phone-or-email?redirect_url=https%3A%2F%2Fwww.tiktok.com%2Fforyou")!,
        userAgent: iPhoneSafariUserAgent,
        dataStoreID: UUID(uuidString: "0FCCCB8C-AFCF-4BF4-B6B7-BF4C85FEC342")!,
        injectedCSS: bundledText("tiktok", "css"),
        injectedJS: bundledText("tiktok", "js"),
        allowedHosts: ["tiktok.com"],
        sessionCookieName: "sessionid"
    )

    static let all: [ReelSource] = [.instagram, .tiktok]

    static let feedJS = bundledText("feed", "js")

    private static func bundledText(_ name: String, _ fileExtension: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: fileExtension),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { preconditionFailure("Missing bundled resource \(name).\(fileExtension)") }
        return text
    }
}
