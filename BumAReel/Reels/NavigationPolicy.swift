import Foundation

enum NavigationDecision: Hashable, Sendable {
    case allow
    case openExternally
    case cancel
}

extension URL {
    var isWebURL: Bool { scheme == "http" || scheme == "https" }
}

extension ReelSource {
    /// A popup counts as a main frame navigation: it loads here or goes to the browser, never to a URL handler.
    func navigationDecision(for url: URL, inMainFrame: Bool) -> NavigationDecision {
        if url.scheme == "about" || allows(url) { return .allow }
        guard url.isWebURL else { return .cancel }
        return inMainFrame ? .openExternally : .allow
    }
}
