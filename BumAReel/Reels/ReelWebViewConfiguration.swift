import WebKit

extension ReelSource {
    /// The shared feed script, then the source's own page script. Run in this order.
    func pageScripts(feedKeys: FeedKeys = .defaults) -> [String] {
        let feedPath = Self.javaScriptLiteral(feedPath)
        return ["((feedPath, keys) => {\n\(Self.feedJS)\n})(\(feedPath), \(feedKeys.json));", injectedJS].filter { !$0.isEmpty }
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

    /// The scripts every page of the source loads with, in the order they run.
    @MainActor
    func userScripts(feedKeys: FeedKeys) -> [WKUserScript] {
        ((injectedCSS.isEmpty ? [] : [styleScript]) + pageScripts(feedKeys: feedKeys)).map {
            WKUserScript(source: $0, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        }
    }

    @MainActor
    func makeWebViewConfiguration(feedKeys: FeedKeys) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: dataStoreID)
        configuration.mediaTypesRequiringUserActionForPlayback = []

        userScripts(feedKeys: feedKeys).forEach(configuration.userContentController.addUserScript)
        return configuration
    }
}
