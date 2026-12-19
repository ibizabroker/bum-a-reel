import Foundation

/// One way to log in to a source, offered by the panel's Log in button.
struct LoginOption: Hashable, Sendable {
    let title: String
    let url: URL
}

struct ReelSource: Identifiable, Hashable, Sendable {
    let id: String
    let displayName: String
    /// The name without the feed kind, for rows that already show the source glyph.
    let shortName: String
    /// Name of the brand glyph in the asset catalog. The glyphs are Simple Icons 16.41.0 (CC0, simpleicons.org). The marks stay their owners' trademarks.
    let iconAsset: String
    let startURL: URL
    /// Path prefix of the feed pages, as opposed to login and other pages of the site.
    let feedPath: String
    /// The ways to log in, never empty. The panel offers a menu when there are several.
    let logins: [LoginOption]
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

    // Safari on macOS freezes the OS token at 10_15_7. Only the Version token tracks the release.
    static let macSafariUserAgent =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 "
        + "(KHTML, like Gecko) Version/27.2 Safari/605.1.15"

    static let instagram = ReelSource(
        id: "instagram",
        displayName: "Instagram Reels",
        shortName: "Instagram",
        iconAsset: "SourceInstagram",
        startURL: URL(string: "https://www.instagram.com/reels/")!,
        feedPath: "/reels",
        logins: [LoginOption(title: "Log in", url: URL(string: "https://www.instagram.com/accounts/login/?next=/reels/")!)],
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
        shortName: "TikTok",
        iconAsset: "SourceTikTok",
        startURL: URL(string: "https://www.tiktok.com/foryou")!,
        feedPath: "/foryou",
        // TikTok sends the finished login to redirect_url.
        logins: [
            LoginOption(title: "Phone, email or username", url: URL(string: "https://www.tiktok.com/login/phone-or-email?redirect_url=https%3A%2F%2Fwww.tiktok.com%2Fforyou")!),
            // Only the TikTok app's own scanner logs in. A phone camera opens a broken TikTok page.
            LoginOption(title: "QR code (TikTok app)", url: URL(string: "https://www.tiktok.com/login/qrcode?redirect_url=https%3A%2F%2Fwww.tiktok.com%2Fforyou")!),
        ],
        userAgent: macSafariUserAgent,
        dataStoreID: UUID(uuidString: "0FCCCB8C-AFCF-4BF4-B6B7-BF4C85FEC342")!,
        injectedCSS: bundledText("tiktok", "css"),
        injectedJS: bundledText("tiktok", "js"),
        allowedHosts: ["tiktok.com"],
        sessionCookieName: "sessionid"
    )

    static let youtube = ReelSource(
        id: "youtube",
        displayName: "YouTube Shorts",
        shortName: "YouTube",
        iconAsset: "SourceYouTube",
        startURL: URL(string: "https://m.youtube.com/shorts")!,
        feedPath: "/shorts",
        logins: [LoginOption(title: "Log in with Google", url: URL(string: googleLogin)!)],
        userAgent: iPhoneSafariUserAgent,
        dataStoreID: UUID(uuidString: "593808AD-61F7-47A5-8D7B-7542E633C7AF")!,
        injectedCSS: bundledText("youtube", "css"),
        injectedJS: bundledText("youtube", "js"),
        allowedHosts: ["youtube.com", "google.com"],
        // Google sets SAPISID and __Secure-3PSID on google.com during the password step, before YouTube's own
        // sign-in hop. Only LOGIN_INFO, set on youtube.com at the end of the hop, marks a finished login.
        sessionCookieName: "LOGIN_INFO"
    )

    private static let googleLogin =
        "https://accounts.google.com/ServiceLogin?service=youtube&uilel=3&passive=true&continue="
        + "https%3A%2F%2Fm.youtube.com%2Fsignin%3Faction_handle_signin%3Dtrue%26app%3Dm%26next%3D"
        + "https%253A%252F%252Fm.youtube.com%252Fshorts"

    static let all: [ReelSource] = [.instagram, .tiktok, .youtube]

    static let feedJS = bundledText("feed", "js")

    private static func bundledText(_ name: String, _ fileExtension: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: fileExtension),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { preconditionFailure("Missing bundled resource \(name).\(fileExtension)") }
        return text
    }
}
