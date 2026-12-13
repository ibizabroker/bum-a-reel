import Testing
import WebKit
@testable import Bum_a_Reel

/// Instagram's mobile reels feed moves, and loads its next page, only on drag gestures.
@MainActor
struct InstagramFeedGestureTests {
    private func feedPage() async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
        webView.loadHTMLString("<body style='margin:0'><div style='height:100vh'><video></video></div></body>", baseURL: ReelSource.instagram.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in ReelSource.instagram.pageScripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        _ = try await webView.evaluateJavaScript("""
        window.drags = [];
        let start = null, last = null;
        addEventListener('pointerdown', (e) => { start = last = e.clientY; }, true);
        addEventListener('pointermove', (e) => { last = e.clientY; }, true);
        addEventListener('pointerup', () => { drags.push(Math.sign(last - start)); }, true);
        0
        """)
        return webView
    }

    private func drags(in webView: WKWebView) async throws -> [Int] {
        try await webView.evaluateJavaScript("window.drags") as? [Int] ?? []
    }

    @Test func dragsUpForTheNextReelAndDownForThePrevious() async throws {
        let webView = try await feedPage()
        let press = { (key: String) in "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: '\(key)', bubbles: true, cancelable: true }));" }
        _ = try await webView.evaluateJavaScript(press("j") + press("ArrowDown") + press("k") + "0")
        #expect(try await drags(in: webView) == [-1, -1, 1])
    }

    @Test func turnsOneWheelFlickIntoOneDragAndKeepsTheFeedFromScrolling() async throws {
        let webView = try await feedPage()
        let flick = "[...Array(8)].map(() => document.body.dispatchEvent(new WheelEvent('wheel', { deltaY: 12, bubbles: true, cancelable: true })))"
        let scrolled = try await webView.evaluateJavaScript("\(flick).some(Boolean)") as? Bool
        #expect(scrolled == false)
        #expect(try await drags(in: webView) == [-1])

        try await Task.sleep(for: .milliseconds(400))
        _ = try await webView.evaluateJavaScript("\(flick.replacingOccurrences(of: "12", with: "-12")); 0")
        #expect(try await drags(in: webView) == [-1, 1])
    }
}
