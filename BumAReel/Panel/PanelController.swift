import AppKit
import SwiftUI

/// What the panel needs from a source's feed.
@MainActor
protocol PanelReel: AnyObject {
    var source: ReelSource { get }
    var onLoginFinished: (() -> Void)? { get set }
    func send(_ command: ReelCommand)
    func applyStoredMute()
    func focus()
    func showLogin(_ login: LoginOption)
    func showFeed()
}

extension ReelController: PanelReel {}

@MainActor
final class PanelController {
    typealias Animator = @MainActor (_ expanded: Bool, _ change: @escaping () -> Void, _ completion: @escaping () -> Void) -> Void

    let model = NotchPanelModel()
    let idleUnloader: IdleUnloader
    private let panel: NSPanel
    private let reels: [ReelSource.ID: any PanelReel]
    private let sources: [ReelSource]
    private let animator: Animator
    private let selectedSourceStore: SelectedSourceStore
    private var phase = PanelPhase.closed
    private var transition = 0
    private var monitors: [Any] = []
    private var keyObserver: (any NSObjectProtocol)?
    private var screen: PanelScreen?
    /// Shows the Settings window, which the status item owns.
    var onOpenSettings: () -> Void = {}

    /// `-BumAReelIdleUnloadSeconds` shortens the wait for manual testing.
    private static var idleTimeout: Duration {
        let seconds = UserDefaults.standard.double(forKey: "BumAReelIdleUnloadSeconds")
        return seconds > 0 ? .seconds(seconds) : IdleUnloader.defaultTimeout
    }

    init(reels: [any PanelReel], panel: NSPanel, animator: @escaping Animator = PanelController.spring, sleep: @escaping IdleUnloader.Sleep = { try await Task.sleep(for: $0) }, defaults: UserDefaults = .standard) {
        self.reels = Dictionary(uniqueKeysWithValues: reels.map { ($0.source.id, $0) })
        sources = reels.map(\.source)
        self.panel = panel
        self.animator = animator
        selectedSourceStore = SelectedSourceStore(defaults: defaults)
        idleUnloader = IdleUnloader(timeout: Self.idleTimeout, sleep: sleep) { [model] in model.loadedSources = [] }
        model.selectedSource = (reels.first { $0.source.id == selectedSourceStore.id } ?? reels[0]).source
        for reel in reels {
            reel.onLoginFinished = { [weak self, source = reel.source] in self?.loginFinished(on: source) }
        }
    }

    convenience init() {
        self.init(reels: ReelSource.all.map { ReelController.shared(for: $0) }, panel: NotchPanel())
        let host = NSHostingView(rootView: NotchPanelView(controller: self))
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

    /// Closes the panel so it does not cover the Settings window.
    func openSettings() {
        dismiss()
        onOpenSettings()
    }

    /// Pauses the shown feed and plays the chosen one in its place, loading it the first time.
    func select(_ source: ReelSource) {
        guard source != model.selectedSource else { return }
        reels[model.selectedSource.id]?.send(.pause)
        model.selectedSource = source
        selectedSourceStore.id = source.id
        model.loadedSources.insert(source.id)
        playSelected()
    }

    /// The header position for the shortcut ⌘1 to ⌘9, or nil for any other key. Bare digits are typed on login pages.
    static func sourceIndex(characters: String?, modifiers: NSEvent.ModifierFlags) -> Int? {
        guard modifiers.intersection(.deviceIndependentFlagsMask) == .command,
              let digit = characters.flatMap(Int.init), (1...9).contains(digit) else { return nil }
        return digit - 1
    }

    /// Selects the source a ⌘-digit key names. Returns whether the key was used.
    func switchSource(characters: String?, modifiers: NSEvent.ModifierFlags) -> Bool {
        guard let index = Self.sourceIndex(characters: characters, modifiers: modifiers), sources.indices.contains(index) else { return false }
        select(sources[index])
        return true
    }

    private func playSelected() {
        guard let reel = reels[model.selectedSource.id] else { return }
        reel.applyStoredMute()
        reel.send(.resume)
        reel.focus()
    }

    private func send(_ event: PanelEvent) {
        let next = phase.on(event)
        guard next != phase else { return }
        phase = next
        transition += 1
        switch next {
        case .opening:
            idleUnloader.panelOpening()
            model.loadedSources.insert(model.selectedSource.id)
            show()
            animate(expanded: true)
            playSelected()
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
        model.enlargement = .none
        layOut()
    }

    func toggleEnlarged() {
        enlarge(model.isEnlarged ? .none : .manual)
    }

    /// Shows the selected source's login page for that option, enlarged until that login finishes.
    func logIn(_ login: LoginOption) {
        let source = model.selectedSource
        reels[source.id]?.showLogin(login)
        if model.canEnlarge, !model.isEnlarged { enlarge(.login(source.id)) }
    }

    private func loginFinished(on source: ReelSource) {
        reels[source.id]?.showFeed()
        if model.enlargement == .login(source.id) { enlarge(.none) }
    }

    private func enlarge(_ enlargement: Enlargement) {
        model.enlargement = enlargement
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
        guard monitors.isEmpty else { return }
        let clickOutside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let window = event.window
            let isForPanel = MainActor.assumeIsolated { window != nil && window === self?.panel }
            guard isForPanel else { return event }
            if event.keyCode == 53 {
                MainActor.assumeIsolated { self?.dismiss() }
                return nil
            }
            let switched = MainActor.assumeIsolated { self?.switchSource(characters: event.charactersIgnoringModifiers, modifiers: event.modifierFlags) ?? false }
            return switched ? nil : event
        }
        monitors = [clickOutside, keys].compactMap { $0 }
        // A click in Settings or another of the app's windows passes the global monitor but takes the keys.
        keyObserver = NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: nil) { [weak self] note in
            let window = note.object as? NSWindow
            MainActor.assumeIsolated {
                guard let self, window !== self.panel else { return }
                self.dismiss()
            }
        }
    }

    private func hide() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        keyObserver.map(NotificationCenter.default.removeObserver)
        keyObserver = nil
        panel.orderOut(nil)
    }
}

