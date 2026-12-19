import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// A page shaped like TikTok's full-page login and signup routes, which are laid out for a desktop window.
@MainActor
struct TikTokLoginPageTests {
    private static let loginPage = """
    <style>
    html, body { margin: 0; height: 100%; }
    .a--DivContainer { display: flex; flex-direction: column; height: 100%; overflow: auto; }
    .a--DivBodyContainer { width: 100vw; overflow: auto; flex: 1 1 0%; }
    .a--DivLoginContainer { width: 363px; margin: 64px auto auto; }
    .a--DivBoxContainer { display: flex; min-width: 280px; }
    .a--DivSelectLabel { width: 115px; height: 44px; }
    .a--DivBottomContainer { height: 84px; display: flex; justify-content: space-between; align-items: center; padding: 0 144px; width: 100%; box-sizing: border-box; }
    .a--DivCopyright { line-height: 28px; }
    </style>
    <div class="a--DivContainer">
        <div id="loginContainer" class="a--DivBodyContainer"><div id="column" class="a--DivLoginContainer">
            <div id="option" data-e2e="channel-item" class="a--DivBoxContainer">Use phone / email / username</div>
            <div style="display: flex">
                <div data-e2e="select-container" style="flex: 1"><div class="a--DivSelectLabel">Month</div></div>
                <div data-e2e="select-container" style="flex: 1"><div class="a--DivSelectLabel">Day</div></div>
                <div data-e2e="select-container" style="flex: 1"><div id="year" class="a--DivSelectLabel">Year</div></div>
            </div>
        </div></div>
        <div class="a--DivBottomContainer">
            <div><select><option>English (US)</option></select></div>
            <div id="copyright" class="a--DivCopyright">© 2026 TikTok</div>
        </div>
    </div>
    """

    private func panel(width: CGFloat, height: CGFloat) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: width, height: height))
        webView.loadHTMLString(Self.loginPage, baseURL: ReelSource.tiktok.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts()
        for script in scripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func box(_ id: String, in webView: WKWebView) async throws -> CGRect {
        let values = try await webView.evaluateJavaScript("""
            const box = document.getElementById('\(id)').getBoundingClientRect(); [box.left, box.top, box.width, box.height]
            """) as? [Double] ?? []
        try #require(values.count == 4)
        return CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }

    @Test(arguments: ["column", "option", "year", "copyright"])
    func fitsTheLoginPageToTheSmallPanel(_ id: String) async throws {
        let webView = try await panel(width: 288, height: 512)
        let frame = try await box(id, in: webView)
        #expect(frame.minX >= 0 && frame.maxX <= 288)
    }

    @Test func keepsTheLoginPageFromScrollingSideways() async throws {
        let webView = try await panel(width: 288, height: 512)
        let overflow = try await webView.evaluateJavaScript("""
            const body = document.getElementById('loginContainer'); body.scrollWidth - body.clientWidth
            """) as? Double
        #expect(overflow == 0)
    }

    @Test func keepsTheCopyrightOnOneLine() async throws {
        let webView = try await panel(width: 432, height: 768)
        let frame = try await box("copyright", in: webView)
        #expect(frame.height <= 28)
    }

    @Test func refitsTheLoginPageWhenThePanelShrinks() async throws {
        let webView = try await panel(width: 432, height: 768)
        webView.setFrameSize(CGSize(width: 288, height: 512))
        try await Task.sleep(for: .milliseconds(100))
        let frame = try await box("column", in: webView)
        #expect(frame.minX >= 0 && frame.maxX <= 288)
    }
}
