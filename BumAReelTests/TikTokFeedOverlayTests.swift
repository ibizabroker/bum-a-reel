import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// The comment sidebar that opens over TikTok's desktop feed, sized for a desktop window.
@MainActor
struct TikTokFeedOverlayTests {
    private static let feed = """
    <style>html, body { margin: 0; height: 100%; }</style>
    <main class="a--DivMainContainer" style="position: relative; height: 100%">
        <div id="column-list-container"></div>
    """

    private static let comments = feed + """
    <style>
    .a--AsideOneColumnSidebar { position: absolute; inset: 0; display: flex; }
    .a--DivCommentSidebarTransitionWrapper { flex: 1 1 296px; width: 296px; }
    .a--SectionCommentSidebarContainer { width: 288px; min-width: 288px; max-width: 288px; margin: 8px 8px 8px 0; height: 400px; }
    </style>
    <aside class="a--AsideOneColumnSidebar"><div class="a--DivCommentSidebarTransitionWrapper">
        <section id="comments" class="a--SectionCommentSidebarContainer">Comments</section>
    </div></aside></main>
    """

    private func panel(_ html: String, width: Double = 288, height: Double = 512) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: width, height: height))
        webView.loadHTMLString(html, baseURL: ReelSource.tiktok.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts
        for script in scripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func box(_ selector: String, in webView: WKWebView) async throws -> CGRect {
        let values = try await webView.evaluateJavaScript("""
            const box = document.querySelector('\(selector)').getBoundingClientRect(); [box.left, box.top, box.width, box.height]
            """) as? [Double] ?? []
        try #require(values.count == 4)
        return CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }

    private func pageWidth(_ webView: WKWebView) async throws -> Double {
        try await webView.evaluateJavaScript("document.documentElement.scrollWidth") as? Double ?? .infinity
    }

    @Test func fitsTheOpenCommentsToTheSmallPanel() async throws {
        let webView = try await panel(Self.comments)
        #expect(try await box("#comments", in: webView).maxX <= 288)
        #expect(try await pageWidth(webView) == 288)
    }

    @Test func spreadsTheOpenCommentsAcrossALargePanel() async throws {
        let webView = try await panel(Self.comments, width: 432, height: 768)
        #expect(try await box("#comments", in: webView).width == 416)
    }
}
