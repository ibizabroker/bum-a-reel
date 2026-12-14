// A logged-out stand-in for the panel's TikTok web view: a non-persistent store, the app's user agent, CSS and scripts.
// usage: harness <reels dir> <url> <steps.js> <measure.js> <shot prefix> <WxH> [WxH ...]
// Loads the url at the first size, runs the steps, then for each size resizes, measures, prints a line and saves a shot.
import AppKit
import WebKit

let args = CommandLine.arguments
guard args.count >= 7 else { print("usage: harness <reels dir> <url> <steps.js> <measure.js> <shot prefix> <WxH> [WxH ...]"); exit(2) }
let reels = URL(fileURLWithPath: args[1])
let read = { (url: URL) in (try? String(contentsOf: url, encoding: .utf8)) ?? "" }
let steps = read(URL(fileURLWithPath: args[3]))
let measure = read(URL(fileURLWithPath: args[4]))
let prefix = args[5]
let sizes = args.dropFirst(6).map { $0.split(separator: "x").compactMap { Double($0) } }

func literal(_ text: String) -> String { String(data: try! JSONEncoder().encode(text), encoding: .utf8)! }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let configuration = WKWebViewConfiguration()
configuration.websiteDataStore = .nonPersistent()
configuration.mediaTypesRequiringUserActionForPlayback = []
// The same scripts in the same order as ReelSource.makeWebViewConfiguration.
let style = "const style = document.createElement('style'); style.textContent = \(literal(read(reels.appending(path: "TikTok/tiktok.css")))); (document.head || document.documentElement).appendChild(style);"
let feed = "(feedPath => {\n\(read(reels.appending(path: "feed.js")))\n})(\"/foryou\");"
for source in [style, feed, read(reels.appending(path: "TikTok/tiktok.js"))] {
    configuration.userContentController.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
}

let window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: sizes[0][0], height: sizes[0][1]), styleMask: [.titled], backing: .buffered, defer: false)
let webView = WKWebView(frame: window.contentView!.bounds, configuration: configuration)
webView.autoresizingMask = [.width, .height]
webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.2 Safari/605.1.15"
window.contentView!.addSubview(webView)
window.orderFrontRegardless()

final class Loaded: NSObject, WKNavigationDelegate {
    var done = false
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { done = true }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { done = true }
}
let loaded = Loaded()
webView.navigationDelegate = loaded

func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

func run(_ script: String) async -> String {
    do {
        let value = try await webView.callAsyncJavaScript(script, contentWorld: .page)
        return value.map { "\($0)" } ?? ""
    } catch {
        return "JS error: \((error as NSError).userInfo["WKJavaScriptExceptionMessage"] ?? error)"
    }
}

func shot(_ path: String) async {
    guard let image = try? await webView.takeSnapshot(configuration: nil), let tiff = image.tiffRepresentation,
          let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: path))
}

Task { @MainActor in
    webView.load(URLRequest(url: URL(string: args[2])!))
    for _ in 0..<300 where !loaded.done { await wait(0.1) }
    await wait(6)
    let stepped = await run(steps)
    if !stepped.isEmpty { print("steps: \(stepped)") }
    var previous: String?
    for size in sizes {
        let name = "\(Int(size[0]))"
        if previous != nil {
            window.setContentSize(NSSize(width: size[0], height: size[1]))
            await wait(1.5)
        }
        let label = previous.map { "\($0)>\(name)" } ?? "fresh \(name)"
        let path = "\(prefix)-\(label.replacingOccurrences(of: "fresh ", with: "").replacingOccurrences(of: ">", with: "to")).png"
        print("\(label): \(await run(measure)) shot=\(path)")
        await shot(path)
        previous = name
    }
    exit(0)
}
app.run()
