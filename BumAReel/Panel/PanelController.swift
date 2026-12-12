import AppKit
import OSLog
import SwiftUI
import WebKit

/// What the panel needs from a source's feed.
@MainActor
protocol PanelReel: AnyObject {
    var source: ReelSource { get }
    func send(_ command: ReelCommand)
    func applyStoredMute()
}

extension ReelController: PanelReel {}

@MainActor
final class PanelController {
    typealias Animator = @MainActor (_ expanded: Bool, _ change: @escaping () -> Void, _ completion: @escaping () -> Void) -> Void

    let model = NotchPanelModel()
    let idleUnloader: IdleUnloader
    private let panel: NSPanel
    private let reels: [ReelSource.ID: any PanelReel]
    private let animator: Animator
    private var phase = PanelPhase.closed
    private var transition = 0
    private var monitors: [Any] = []
    private var screen: PanelScreen?

    /// `-BumAReelIdleUnloadSeconds` shortens the wait for manual testing.
    private static var idleTimeout: Duration {
        let seconds = UserDefaults.standard.double(forKey: "BumAReelIdleUnloadSeconds")
        return seconds > 0 ? .seconds(seconds) : IdleUnloader.defaultTimeout
    }

    init(reels: [any PanelReel], panel: NSPanel, animator: @escaping Animator = PanelController.spring, sleep: @escaping IdleUnloader.Sleep = { try await Task.sleep(for: $0) }) {
        self.reels = Dictionary(uniqueKeysWithValues: reels.map { ($0.source.id, $0) })
        self.panel = panel
        self.animator = animator
        idleUnloader = IdleUnloader(timeout: Self.idleTimeout, sleep: sleep) { [model] in model.feedsLoaded = false }
        model.selectedSource = reels[0].source
    }

    convenience init() {
        self.init(reels: ReelSource.all.map { ReelController.shared(for: $0) }, panel: NotchPanel())
        let host = NSHostingView(rootView: NotchPanelView(model: model, toggleEnlarged: { [weak self] in self?.toggleEnlarged() }, setEnlarged: { [weak self] in self?.setEnlarged($0) }))
        host.sizingOptions = []
        panel.contentView = host
    }

    func toggle(on screen: PanelScreen) {
        if phase.on(.toggle) == .opening { place(on: screen) }
        send(.toggle)
    }

    func dismiss() {
        send(.dismiss)
    }

    private func send(_ event: PanelEvent) {
        let next = phase.on(event)
        guard next != phase else { return }
        phase = next
        transition += 1
        switch next {
        case .opening:
            idleUnloader.panelOpening()
            model.feedsLoaded = true
            show()
            animate(expanded: true)
            let reel = reels[model.selectedSource.id]
            reel?.applyStoredMute()
            reel?.send(.resume)
        case .closing:
            reels.values.forEach { $0.send(.pause) }
            animate(expanded: false)
        case .closed:
            hide()
            idleUnloader.panelClosed()
        case .open:
            break
        }
    }

    private func place(on screen: PanelScreen) {
        self.screen = screen
        model.storedSize = PanelSizeStore().current
        model.isEnlarged = false
        layOut()
    }

    private func toggleEnlarged() {
        setEnlarged(!model.isEnlarged)
    }

    private func setEnlarged(_ enlarged: Bool) {
        model.isEnlarged = enlarged
        layOut()
    }

    private func layOut() {
        guard let screen else { return }
        model.layout = NotchGeometry.layout(screenFrame: screen.frame, notch: screen.notch, size: model.size)
        panel.setFrame(model.layout.frame, display: phase != .closed)
    }

    private func animate(expanded: Bool) {
        let id = transition
        animator(expanded) { [model] in
            model.isExpanded = expanded
        } _: { [weak self] in
            guard let self, self.transition == id else { return }
            self.send(.animationEnded)
        }
    }

    static func spring(expanded: Bool, change: @escaping () -> Void, completion: @escaping () -> Void) {
        let spring = Animation.spring(duration: expanded ? 0.45 : 0.3, bounce: expanded ? 0.2 : 0)
        withAnimation(spring, completionCriteria: .logicallyComplete, change, completion: completion)
    }

    private func show() {
        panel.orderFrontRegardless()
        panel.makeKey()
        focusReel()
        guard monitors.isEmpty else { return }
        let clickOutside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
        let escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return event }
            MainActor.assumeIsolated { self?.dismiss() }
            return nil
        }
        monitors = [clickOutside, escape].compactMap { $0 }
    }

    /// Hands keyboard focus to the visible feed so keys reach the page without a click first.
    private func focusReel() {
        panel.contentView?.layoutSubtreeIfNeeded()
        let source = model.selectedSource
        guard let webView = panel.contentView?.firstDescendant(of: WKWebView.self, where: { $0.url.map(source.allows) ?? false }),
              panel.makeFirstResponder(webView) else { return }
        Logger.panel.debug("focused \(source.id, privacy: .public) at \(webView.url?.absoluteString ?? "", privacy: .public)")
    }

    private func hide() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        panel.orderOut(nil)
    }
}

private extension Logger {
    static let panel = Logger(subsystem: "com.ibizabroker.bumareel", category: "panel")
}

private extension NSView {
    func firstDescendant<T: NSView>(of type: T.Type, where matches: (T) -> Bool) -> T? {
        for subview in subviews {
            if let match = subview as? T, matches(match) { return match }
            if let match = subview.firstDescendant(of: type, where: matches) { return match }
        }
        return nil
    }
}
