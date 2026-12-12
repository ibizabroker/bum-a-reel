import Observation
import WebKit

@MainActor
@Observable
final class ReelController: NSObject {
    let source: ReelSource
    private(set) var loginState: LoginState = .unknown
    @ObservationIgnored private weak var webView: WKWebView?

    init(source: ReelSource) {
        self.source = source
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
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        cookieStore.add(self)
        refreshLoginState(from: cookieStore)
    }

    func send(_ command: ReelCommand) {
        webView?.evaluateJavaScript(command.javaScript, completionHandler: nil)
    }

    private func refreshLoginState(from cookieStore: WKHTTPCookieStore) {
        Task {
            loginState = source.loginState(cookies: await cookieStore.allCookies())
        }
    }
}

extension ReelController: WKHTTPCookieStoreObserver {
    func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        refreshLoginState(from: cookieStore)
    }
}
