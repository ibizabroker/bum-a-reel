import AppKit
import SwiftUI
import WebKit

struct ReelView: View {
    let source: ReelSource

    var body: some View {
        ReelWebView(controller: .shared(for: source))
    }
}

struct ReelWebView: NSViewRepresentable {
    let controller: ReelController

    func makeCoordinator() -> Coordinator {
        Coordinator(source: controller.source)
    }

    func makeNSView(context: Context) -> WKWebView {
        let source = controller.source
        let webView = FocusingWebView(frame: .zero, configuration: source.makeWebViewConfiguration())
        webView.customUserAgent = source.userAgent
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.underPageBackgroundColor = .black
        webView.load(URLRequest(url: source.startURL))
        controller.attach(webView)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let source: ReelSource

        init(source: ReelSource) {
            self.source = source
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url else { return .cancel }
            if url.scheme == "about" || source.allows(url) { return .allow }
            if navigationAction.targetFrame?.isMainFrame == false { return .allow }
            if url.scheme == "http" || url.scheme == "https" {
                NSWorkspace.shared.open(url)
            }
            return .cancel
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard let url = navigationAction.request.url else { return nil }
            if source.allows(url) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
            return nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            ReelController.shared(for: source).applyStoredMute()
        }
    }
}

final class FocusingWebView: WKWebView {
    // Instagram pauses the current reel whenever the document loses focus.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }
}
