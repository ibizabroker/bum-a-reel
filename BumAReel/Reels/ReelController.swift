import Observation
import WebKit

@MainActor
@Observable
final class ReelController: NSObject {
    let source: ReelSource
    let shortcuts: ShortcutStore
    private(set) var loginState: LoginState = .unknown
    @ObservationIgnored private weak var webView: WKWebView?
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var urlObservation: NSKeyValueObservation?
    /// Called when the session cookie appears after the user was logged out.
    @ObservationIgnored var onLoginFinished: (() -> Void)?

    init(source: ReelSource, shortcuts: ShortcutStore = .shared) {
        self.source = source
        self.shortcuts = shortcuts
        super.init()
        shortcuts.onChange { [weak self] in self?.applyShortcuts() }
    }

    private static var controllers: [ReelSource.ID: ReelController] = [:]

    /// The controller of the source's one web view, for sending commands and reading login state.
    static func shared(for source: ReelSource) -> ReelController {
        if let controller = controllers[source.id] { return controller }
        let controller = ReelController(source: source)
        controllers[source.id] = controller
        return controller
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        webView.configuration.websiteDataStore.httpCookieStore.add(self)
        webView.configuration.userContentController.add(self, name: "bumAReel")
        // Instagram can leave the login form for the next page in script, so no page load finishes.
        urlObservation = webView.observe(\.url) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.refreshLoginState() }
        }
        refreshLoginState()
    }

    func send(_ command: ReelCommand) {
        webView?.evaluateJavaScript(command.javaScript, completionHandler: nil)
    }

    /// Hands the live page the new keys, and the pages it loads next, without a reload.
    private func applyShortcuts() {
        let keys = shortcuts.feedKeys
        send(.setKeys(keys))
        guard let userContentController = webView?.configuration.userContentController else { return }
        userContentController.removeAllUserScripts()
        source.userScripts(feedKeys: keys).forEach(userContentController.addUserScript)
    }

    func showLogin(_ login: LoginOption) {
        webView?.load(URLRequest(url: login.url))
    }

    /// Leaves the login page for the feed, and keeps the reel the user is already watching.
    func showFeed() {
        guard let webView, !(webView.url.map(source.isFeed) ?? false) else { return }
        webView.load(URLRequest(url: source.startURL))
    }

    /// Loads the feed again, so the page reflects cookies or site data that changed underneath it.
    func reload() {
        webView?.load(URLRequest(url: source.startURL))
    }

    /// Gives the page keyboard focus. Instagram pauses the reel while its document is unfocused.
    func focus() {
        guard let webView else { return }
        webView.window?.makeFirstResponder(webView)
    }

    func applyStoredMute() {
        send(.setMuted(MuteStore().isMuted))
    }

    /// WebKit on macOS 26 can skip the cookie change notice, so page loads and URL changes read the cookie too.
    func refreshLoginState() {
        guard let cookieStore = webView?.configuration.websiteDataStore.httpCookieStore else { return }
        // Instagram rewrites many cookies at once, so a burst of changes becomes one read.
        refreshTask?.cancel()
        refreshTask = Task {
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled else { return }
            let state = source.loginState(cookies: await cookieStore.allCookies())
            let finishedLogin = loginState == .loggedOut && state == .loggedIn
            loginState = state
            if finishedLogin { onLoginFinished?() }
        }
    }
}

extension ReelController: WKHTTPCookieStoreObserver {
    func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        refreshLoginState()
    }
}

extension ReelController: WKScriptMessageHandler {
    /// The page reports a mute toggled from the keyboard, so the choice outlives the page and the app.
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let muted = (message.body as? [String: Any])?["muted"] as? Bool else { return }
        MuteStore().isMuted = muted
    }
}
