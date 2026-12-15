// A logged-out stand-in for a source's panel web view: a non-persistent store, the source's user agent, CSS and scripts.
// usage: harness --feed-js F --feed-path P --css C --js J --ua UA <url> <steps.js> <measure.js> <shot prefix> <WxH> [WxH ...]
// Loads the url at the first size, runs the steps, then for each size resizes, measures, prints a line and saves a shot.
import AppKit
import WebKit

let usage = "usage: harness --feed-js F --feed-path P --css C --js J --ua UA <url> <steps.js> <measure.js> <shot prefix> <WxH> [WxH ...]"
var options: [String: String] = [:]
var args: [String] = []
var rest = CommandLine.arguments.dropFirst()
while let word = rest.popFirst() {
    if word.hasPrefix("--") {
        guard let value = rest.popFirst() else { print(usage); exit(2) }
        options[word] = value
    } else {
        args.append(word)
    }
}
guard args.count >= 5, ["--feed-js", "--feed-path", "--css", "--js", "--ua"].allSatisfy({ options[$0] != nil }) else { print(usage); exit(2) }
let read = { (path: String) in (try? String(contentsOfFile: path, encoding: .utf8)) ?? "" }
let steps = read(args[1])
let measure = read(args[2])
let prefix = args[3]
let sizes = args.dropFirst(4).map { $0.split(separator: "x").compactMap { Double($0) } }

func literal(_ text: String) -> String { String(data: try! JSONEncoder().encode(text), encoding: .utf8)! }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let configuration = WKWebViewConfiguration()
configuration.websiteDataStore = .nonPersistent()
configuration.mediaTypesRequiringUserActionForPlayback = []
// The same scripts in the same order as ReelSource.makeWebViewConfiguration.
let style = "const style = document.createElement('style'); style.textContent = \(literal(read(options["--css"]!))); (document.head || document.documentElement).appendChild(style);"
let feed = "(feedPath => {\n\(read(options["--feed-js"]!))\n})(\(literal(options["--feed-path"]!)));"
for source in [style, feed, read(options["--js"]!)] {
    configuration.userContentController.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
}

let window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: sizes[0][0], height: sizes[0][1]), styleMask: [.titled], backing: .buffered, defer: false)
let webView = WKWebView(frame: window.contentView!.bounds, configuration: configuration)
webView.autoresizingMask = [.width, .height]
webView.customUserAgent = options["--ua"]!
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
    webView.load(URLRequest(url: URL(string: args[0])!))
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
