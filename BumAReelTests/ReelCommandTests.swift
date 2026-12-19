import Testing
import WebKit
@testable import Bum_a_Reel

struct ReelCommandTests {
    @Test(arguments: [
        (ReelCommand.next, "window.bumAReel?.next()"),
        (.previous, "window.bumAReel?.previous()"),
        (.togglePlay, "window.bumAReel?.togglePlay()"),
        (.pause, "window.bumAReel?.pause()"),
        (.resume, "window.bumAReel?.resume()"),
        (.toggleMute, "window.bumAReel?.toggleMute()"),
        (.setMuted(true), "window.bumAReel?.setMuted(true)"),
        (.setMuted(false), "window.bumAReel?.setMuted(false)"),
        (.beginWheelGesture, "window.bumAReel?.beginWheelGesture()"),
        (.setKeys(FeedKeys { _ in nil }), "window.bumAReel?.setKeys({\"next\":[{\"key\":\"arrowdown\",\"modifiers\":[]}],\"previous\":[{\"key\":\"arrowup\",\"modifiers\":[]}],\"toggleMute\":[],\"togglePlay\":[]})"),
    ])
    func mapsToFeedScriptCall(_ command: ReelCommand, _ expected: String) {
        #expect(command.javaScript == expected)
    }

    @MainActor
    @Test(arguments: ReelSource.all, [ReelCommand.next, .previous, .togglePlay, .pause, .resume, .toggleMute, .setMuted(true), .beginWheelGesture, .setKeys(.defaults)])
    func feedScriptRunsCommandOnEmptyPage(_ source: ReelSource, _ command: ReelCommand) async throws {
        let webView = WKWebView()
        for script in source.pageScripts() { _ = try await webView.evaluateJavaScript(script + "; 0") }
        let apiType = try await webView.evaluateJavaScript("typeof window.bumAReel")
        #expect(apiType as? String == "object")
        _ = try await webView.evaluateJavaScript(command.javaScript + "; 0")
    }
}
