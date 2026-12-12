import WebKit

extension ReelSource {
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
        if !injectedJS.isEmpty {
            configuration.userContentController.addUserScript(
                WKUserScript(source: injectedJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }
        return configuration
    }
}
