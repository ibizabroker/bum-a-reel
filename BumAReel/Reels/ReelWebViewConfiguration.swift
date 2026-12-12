import WebKit

extension ReelSource {
    /// The shared feed script, then the source's own page script. Run in this order.
    var pageScripts: [String] {
        let feedPath = Self.javaScriptLiteral(feedPath)
        return ["(feedPath => {\n\(Self.feedJS)\n})(\(feedPath));", injectedJS].filter { !$0.isEmpty }
    }

    private static func javaScriptLiteral(_ text: String) -> String {
        guard let data = try? JSONEncoder().encode(text), let literal = String(data: data, encoding: .utf8)
        else { preconditionFailure("A string always encodes as JSON") }
        return literal
    }

    @MainActor
    func makeWebViewConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: dataStoreID)
        configuration.mediaTypesRequiringUserActionForPlayback = []

        if !injectedCSS.isEmpty {
            let escaped = injectedCSS
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "`", with: "\\`")
            let source = """
            const style = document.createElement('style');
            style.textContent = `\(escaped)`;
            (document.head || document.documentElement).appendChild(style);
            """
            configuration.userContentController.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }
        for script in pageScripts {
            configuration.userContentController.addUserScript(
                WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }
        return configuration
    }
}
