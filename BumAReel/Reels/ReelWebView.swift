import AppKit
import SwiftUI
import WebKit

struct ReelView: View {
    let source: ReelSource
    let isShown: Bool

    var body: some View {
        ReelWebView(controller: .shared(for: source), isShown: isShown)
    }
}

struct ReelWebView: NSViewRepresentable {
    let controller: ReelController
    let isShown: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeNSView(context: Context) -> FeedWebView {
        let source = controller.source
        let webView = FeedWebView(frame: .zero, configuration: source.makeWebViewConfiguration(feedKeys: controller.shortcuts.feedKeys))
        webView.isShown = isShown
        webView.customUserAgent = source.userAgent
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.underPageBackgroundColor = .black
        webView.load(URLRequest(url: source.startURL))
        controller.attach(webView)
        return webView
    }

    func updateNSView(_ webView: FeedWebView, context: Context) {
        webView.isShown = isShown
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let controller: ReelController

        init(controller: ReelController) {
            self.controller = controller
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url else { return .cancel }
            let inMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
            switch controller.source.navigationDecision(for: url, inMainFrame: inMainFrame) {
            case .allow: return .allow
            case .openExternally:
                openExternally(url)
                return .cancel
            case .cancel: return .cancel
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard let url = navigationAction.request.url else { return nil }
            switch controller.source.navigationDecision(for: url, inMainFrame: true) {
            case .allow: webView.load(navigationAction.request)
            case .openExternally: openExternally(url)
            case .cancel: break
            }
            return nil
        }

        private func openExternally(_ url: URL) {
            guard url.isWebURL else { return }
            NSWorkspace.shared.open(url)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            controller.applyStoredMute()
            controller.refreshLoginState()
        }
    }
}

final class FeedWebView: WKWebView {
    /// Whether the panel shows this feed. Only the shown feed takes the keys.
    var isShown = true {
        didSet { if isShown, !oldValue { window?.makeFirstResponder(self) } }
    }

    // Instagram pauses the current reel whenever the document loses focus.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    // DOM wheel events carry no gesture phases, so the page hears when a trackpad gesture begins.
    override func scrollWheel(with event: NSEvent) {
        if event.phase == .began {
            evaluateJavaScript(ReelCommand.beginWheelGesture.javaScript, completionHandler: nil)
        }
        super.scrollWheel(with: event)
    }
}
