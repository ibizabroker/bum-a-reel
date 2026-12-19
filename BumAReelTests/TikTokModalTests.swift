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
    .a--DivContentContainer { position: relative; margin: auto; overflow: hidden; display: flex; width: 428px; height: 562px; transition: 300ms; }
    .a--DivModalContent { width: 550px; display: flex; flex-direction: column; padding-bottom: 64px; }
    .a--DivContainer { position: absolute; bottom: 0; width: 100%; height: 64px; }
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
            <div id="footer" class="a--DivContainer">Don’t have an account? Sign up</div>
        </div>
    </div></div></div>
    """

    /// The birthday step with its month list open. TikTok gives every option its own scroll area,
    /// and the list's scrollbar takes its width from them as it does with a mouse attached.
    private static let birthday = loginModal.replacingOccurrences(of: "<h2 id=\"title\"", with: """
        <style>#months::-webkit-scrollbar { width: 8px; }</style>
        <div style="display: flex">
            <div data-e2e="select-container" style="position: relative; flex: 1">Month
                <div id="months" data-e2e="select-list" style="position: absolute; top: 50px; left: 0; right: 0; width: 100%; max-height: 320px; overflow: auto">
                    <div id="september" style="height: 34px; overflow: auto; padding: 0 12px; font-size: 16px">September</div>
                    <div style="height: 400px"></div>
                </div>
            </div>
            <div data-e2e="select-container" style="flex: 1">Day</div>
            <div data-e2e="select-container" style="flex: 1">Year</div>
        </div>
        <button id="next">Next</button>
        <h2 id="title"
    """)

    private static let interestPicker = """
    <style>html, body { margin: 0; }</style>
    <div id="picker" role="dialog" data-testid="tux-web-modal" style="position: fixed; inset: 0 32px; margin: auto; max-width: 100vw; width: 468px; height: 400px">
        <div id="close" style="position: absolute; top: 12px; right: 12px; width: 40px; height: 40px"></div>
    </div>
    """

    private func panel(_ html: String, size: PanelSize = .small) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(origin: .zero, size: size.videoSize))
        webView.loadHTMLString(html, baseURL: ReelSource.tiktok.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts()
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

    @Test func keepsTheLoginModalsFooterInsideThePanelAfterItShrinks() async throws {
        let webView = try await panel(Self.loginModal, size: .medium)
        webView.frame.size = PanelSize.small.videoSize
        try await Task.sleep(for: .milliseconds(600))
        let bottom = try await webView.evaluateJavaScript("document.getElementById('footer').getBoundingClientRect().bottom") as? Double
        #expect(bottom ?? .infinity <= 512)
    }

    @Test func keepsTheInterestPickersCloseButtonInsideThePanel() async throws {
        let webView = try await panel(Self.interestPicker)
        let edge = try await right("close", in: webView)
        #expect(edge <= 288)
    }

    @Test func pushesNextBelowTheOpenMonthList() async throws {
        let webView = try await panel(Self.birthday)
        let gap = try await webView.evaluateJavaScript("""
            document.getElementById('next').getBoundingClientRect().top - document.getElementById('months').getBoundingClientRect().bottom
            """) as? Double
        #expect(gap ?? -1 >= 0)
    }

    @Test func showsEachMonthWithoutAScrollbarOfItsOwn() async throws {
        let webView = try await panel(Self.birthday)
        let overflow = try await webView.evaluateJavaScript("""
            const option = document.getElementById('september'); option.scrollWidth - option.clientWidth
            """) as? Double
        #expect(overflow == 0)
    }

    /// TikTok renders every way to log in with the same markup, so the React props it passes are the only difference.
    private static let logins = """
    <div id="options">
        <div><div id="qr" data-e2e="channel-item">Use QR code</div></div>
        <div><div id="email" data-e2e="channel-item">Use phone or email</div></div>
        <div><div id="facebook" data-e2e="channel-item">Continue with Facebook</div></div>
        <div><div id="google" data-e2e="channel-item">Continue with Google</div></div>
        <div><div id="apple" data-e2e="channel-item">Continue with Apple</div></div>
    </div>
    """

    private func hydrate(_ webView: WKWebView) async throws {
        _ = try await webView.evaluateJavaScript("""
            for (const [id, platformType] of [['qr', 'qr'], ['email', 'email'], ['facebook', 'facebook'], ['google', 'google'], ['apple', 'apple']]) {
                document.getElementById(id).__reactFiber$test = { memoizedProps: {}, return: { memoizedProps: {}, return: { memoizedProps: { platformType } } } };
            }
            document.body.append(document.createElement('div'));
            0
            """)
        try await Task.sleep(for: .milliseconds(100))
    }

    private func isShown(_ id: String, in webView: WKWebView) async throws -> Bool {
        try await webView.evaluateJavaScript("document.getElementById('\(id)').offsetParent !== null") as? Bool ?? false
    }

    @Test(arguments: ["facebook", "google", "apple"])
    func hidesLoginsThatNeedAPopup(_ id: String) async throws {
        let webView = try await panel(Self.logins)
        try await hydrate(webView)
        let shown = try await isShown(id, in: webView)
        #expect(shown == false)
    }

    @Test(arguments: ["qr", "email"])
    func keepsTheQRCodeAndPhoneOrEmailLogins(_ id: String) async throws {
        let webView = try await panel(Self.logins)
        try await hydrate(webView)
        let shown = try await isShown(id, in: webView)
        #expect(shown)
    }

    private static let loginModalQRStep = """
    <div id="instruction">Scan the code with your phone camera</div>
    <div><div data-e2e="qr-code"><canvas></canvas></div></div>
    """

    @Test func tellsUsersToScanTheModalsQRCodeWithTheTikTokApp() async throws {
        let webView = try await panel(Self.loginModalQRStep)
        _ = try await webView.evaluateJavaScript("document.body.append(document.createElement('div')); 0")
        try await Task.sleep(for: .milliseconds(100))
        let text = try await webView.evaluateJavaScript("document.getElementById('instruction').innerText.trim()") as? String
        #expect(text == """
            1. Open the TikTok app, tap Search, then the scan icon at the top right
            2. Scan this code and confirm. The phone camera app does not work.
            """)
    }
}
