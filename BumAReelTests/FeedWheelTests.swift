import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// Wheel handling shared by every source. Only the shared feed script runs here,
/// and its step is replaced by a recorder, as a source replaces it with its own.
@MainActor
struct FeedWheelTests {
    private func feedPage() async throws -> WKWebView {
        let webView = FeedWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500), configuration: WKWebViewConfiguration())
        webView.loadHTMLString("""
        <body style='margin:0'><div id='feed' style='height:100vh; overflow-y:scroll'><div style='height:200vh'><video></video></div></div>
        <div id='comments' style='height:50px; overflow-y:scroll'><div style='height:500px'></div></div></body>
        """, baseURL: ReelSource.instagram.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        _ = try await webView.evaluateJavaScript(ReelSource.instagram.pageScripts()[0] + "; 0")
        _ = try await webView.evaluateJavaScript("window.steps = []; window.bumAReel.step = (direction) => steps.push(direction); 0")
        return webView
    }

    private func steps(in webView: WKWebView) async throws -> [Int] {
        try await webView.evaluateJavaScript("window.steps") as? [Int] ?? []
    }

    /// Dispatches wheel events on `target` and reports whether any of them was left to scroll natively.
    private func wheel(_ deltas: [Int], on target: String = "feed", in webView: WKWebView) async throws -> Bool {
        try await webView.evaluateJavaScript("""
        \(deltas).map((deltaY) => document.getElementById('\(target)').dispatchEvent(new WheelEvent('wheel', { deltaY, bubbles: true, cancelable: true }))).some(Boolean)
        """) as? Bool ?? true
    }

    /// A trackpad flick: the app sees the gesture begin, then the page gets its wheel events and momentum,
    /// which run on until the next flick begins.
    private func flick(_ webView: WKWebView, deltaY: Int) async throws {
        let began = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 0, wheel2: 0, wheel3: 0)!
        began.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        began.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(CGScrollPhase.began.rawValue))
        webView.scrollWheel(with: NSEvent(cgEvent: began)!)
        _ = try await wheel(([2, 12, 24, 20] + (0..<20).map { 10 - $0 / 2 }).map { $0 * deltaY }, in: webView)
    }

    @Test func stepsOnceForEachTrackpadFlickEvenWhenItStartsDuringTheLastOnesMomentum() async throws {
        let webView = try await feedPage()
        for deltaY in [1, 1, -1] { try await flick(webView, deltaY: deltaY) }
        #expect(try await steps(in: webView) == [1, 1, -1])
    }

    @Test func turnsOneMouseWheelTurnIntoOneStepAndKeepsTheFeedFromScrolling() async throws {
        let webView = try await feedPage()
        #expect(try await wheel(Array(repeating: 12, count: 8), in: webView) == false)
        #expect(try await steps(in: webView) == [1])

        try await Task.sleep(for: .milliseconds(400))
        _ = try await wheel(Array(repeating: -12, count: 8), in: webView)
        #expect(try await steps(in: webView) == [1, -1])
    }

    @Test func leavesOtherScrollersToScrollNatively() async throws {
        let webView = try await feedPage()
        #expect(try await wheel(Array(repeating: 12, count: 8), on: "comments", in: webView))
        #expect(try await steps(in: webView).isEmpty)
    }
}
