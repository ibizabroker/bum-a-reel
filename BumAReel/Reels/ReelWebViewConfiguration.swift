import WebKit

extension ReelSource {
    /// The shared feed script, then the source's own page script. Run in this order.
    var pageScripts: [String] {
        let feedPath = Self.javaScriptLiteral(feedPath)
        return ["(feedPath => {\n\(Self.feedJS)\n})(\(feedPath));", injectedJS].filter { !$0.isEmpty }
    }

    var styleScript: String {
        """
        const style = document.createElement('style');
        style.textContent = \(Self.javaScriptLiteral(injectedCSS));
        (document.head || document.documentElement).appendChild(style);
        """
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

        let scripts = (injectedCSS.isEmpty ? [] : [styleScript]) + pageScripts
        for script in scripts {
            configuration.userContentController.addUserScript(
                WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }
        return configuration
    }
}
