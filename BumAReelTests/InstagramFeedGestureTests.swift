import Testing
import WebKit
@testable import Bum_a_Reel

/// Instagram's mobile reels feed moves, and loads its next page, only on drag gestures.
@MainActor
struct InstagramFeedGestureTests {
    private func feedPage(_ webView: WKWebView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))) async throws -> WKWebView {
        webView.loadHTMLString("<body style='margin:0'><div style='height:100vh'><video></video></div></body>", baseURL: ReelSource.instagram.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in ReelSource.instagram.pageScripts() { _ = try await webView.evaluateJavaScript(script + "; 0") }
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

    /// A trackpad flick: the app sees the gesture begin, then the page gets its wheel events and momentum,
    /// which run on until the next flick begins.
    private func flick(_ webView: WKWebView, deltaY: Int) async throws {
        let began = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 0, wheel2: 0, wheel3: 0)!
        began.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        began.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(CGScrollPhase.began.rawValue))
        webView.scrollWheel(with: NSEvent(cgEvent: began)!)
        let deltas = [2, 12, 24, 20] + (0..<20).map { 10 - $0 / 2 }
        _ = try await webView.evaluateJavaScript("""
        \(deltas.map { $0 * deltaY }).forEach((deltaY) => document.body.dispatchEvent(new WheelEvent('wheel', { deltaY, bubbles: true, cancelable: true }))); 0
        """)
    }

    @Test func movesOneReelForEachTrackpadFlickEvenWhenItStartsDuringTheLastOnesMomentum() async throws {
        let webView = try await feedPage(FeedWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500), configuration: WKWebViewConfiguration()))
        for deltaY in [1, 1, -1] { try await flick(webView, deltaY: deltaY) }
        let moves = try await drags(in: webView)
        #expect(moves == [-1, -1, 1])
    }
}
