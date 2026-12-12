import Foundation
import Testing
@testable import Bum_a_Reel

struct NavigationPolicyTests {
    private func decision(_ url: String, inMainFrame: Bool = true) -> NavigationDecision {
        ReelSource.instagram.navigationDecision(for: URL(string: url)!, inMainFrame: inMainFrame)
    }

    @Test(arguments: [true, false])
    func allowsTheSourcesOwnPages(_ inMainFrame: Bool) {
        #expect(decision("https://www.instagram.com/reels/", inMainFrame: inMainFrame) == .allow)
        #expect(decision("about:blank", inMainFrame: inMainFrame) == .allow)
    }

    @Test func opensForeignWebLinksInTheBrowser() {
        #expect(decision("https://example.com/") == .openExternally)
        #expect(decision("http://evilinstagram.com/") == .openExternally)
    }

    @Test func letsSubframesLoadForeignWebPages() {
        #expect(decision("https://www.google.com/recaptcha/", inMainFrame: false) == .allow)
    }

    @Test(arguments: ["someapp://open?x=1", "mailto:a@b.c", "file:///etc/hosts", "javascript:alert(1)"])
    func cancelsOtherSchemesInEveryFrame(_ url: String) {
        #expect(decision(url) == .cancel)
        #expect(decision(url, inMainFrame: false) == .cancel)
    }
}
