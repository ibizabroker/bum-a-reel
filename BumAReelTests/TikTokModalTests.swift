import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// Pages shaped like TikTok's logged-out modals in a small panel: the login modal, sized for a desktop window,
/// and the TUX modal that asks what to watch.
@MainActor
struct TikTokModalTests {
    private static let loginModal = """
    <style>
    html, body { margin: 0; height: 100%; }
    .a--DivModalContainer { position: fixed; inset: 0; overflow: auto; }
    .a--DivCenterWrapper { width: 100vw; height: 100%; display: flex; align-items: center; justify-content: center; }
    .a--DivContentContainer { position: relative; margin: auto; overflow: hidden; display: flex; width: 428px; height: 562px; }
    .a--DivModalContent { width: 550px; display: flex; flex-direction: column; }
    .a--H2Title { width: 320px; max-width: 320px; margin: 64px auto 16px; }
    .a--DivLoginOptionContainer { padding: 8px 32px 0 40px; }
    .a--DivBoxContainer { width: 300px; min-width: 280px; }
    </style>
    <div id="frame" class="a--DivModalContainer"><div class="a--DivCenterWrapper"><div class="a--DivContentContainer">
        <div id="dialog" role="dialog" class="a--DivModalContent">
            <h2 id="title" class="a--H2Title">Log in to TikTok</h2>
            <div class="a--DivLoginOptionContainer">
                <div><div id="qr" data-e2e="channel-item" class="a--DivBoxContainer">Use QR code</div></div>
            </div>
        </div>
    </div></div></div>
    """

    private static let interestPicker = """
    <style>html, body { margin: 0; }</style>
    <div id="picker" role="dialog" data-testid="tux-web-modal" style="position: fixed; inset: 0 32px; margin: auto; max-width: 100vw; width: 468px; height: 400px">
        <div id="close" style="position: absolute; top: 12px; right: 12px; width: 40px; height: 40px"></div>
    </div>
    """

    private func panel(_ html: String) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 288, height: 512))
        webView.loadHTMLString(html, baseURL: ReelSource.tiktok.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts
        for script in scripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func right(_ id: String, in webView: WKWebView) async throws -> Double {
        try await webView.evaluateJavaScript("document.getElementById('\(id)').getBoundingClientRect().right") as? Double ?? .infinity
    }

    @Test(arguments: ["dialog", "title", "qr"])
    func fitsTheLoginModalToTheSmallPanel(_ id: String) async throws {
        let webView = try await panel(Self.loginModal)
        let edge = try await right(id, in: webView)
        #expect(edge <= 288)
    }

    @Test func keepsTheInterestPickersCloseButtonInsideThePanel() async throws {
        let webView = try await panel(Self.interestPicker)
        let edge = try await right("close", in: webView)
        #expect(edge <= 288)
    }
}
