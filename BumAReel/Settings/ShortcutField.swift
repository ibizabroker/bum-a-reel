import AppKit
import SwiftUI

/// A field that takes the next key press whole. KeyboardShortcuts' recorder registers system-wide hotkeys
/// and refuses plain letters, which the panel's keys are, so panel keys are recorded here.
struct ShortcutField: NSViewRepresentable {
    let title: String
    let keys: String
    let isRecording: Bool
    let onStart: () -> Void
    let onKey: (NSEvent) -> Void
    let onCancel: () -> Void

    func makeNSView(context: Context) -> RecorderView {
        RecorderView()
    }

    func updateNSView(_ view: RecorderView, context: Context) {
        view.title = title
        view.keys = keys
        view.isRecording = isRecording
        view.onStart = onStart
        view.onKey = onKey
        view.onCancel = onCancel
    }

    static func dismantleNSView(_ view: RecorderView, coordinator: ()) {
        view.tearDown()
    }
}

final class RecorderView: NSView {
    var title = "" { didSet { refresh() } }
    var keys = "" { didSet { refresh() } }
    var isRecording = false { didSet { refresh(); watchKeys(isRecording) } }
    var onStart: () -> Void = {}
    var onKey: (NSEvent) -> Void = { _ in }
    var onCancel: () -> Void = {}
    private var resignObserver: (any NSObjectProtocol)?
    private var keyMonitor: Any?

    override init(frame: NSRect) {
        super.init(frame: frame)
        focusRingType = .exterior
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    required init?(coder: NSCoder) { nil }

    override var acceptsFirstResponder: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: 112, height: 22) }

    private var shown: String { isRecording ? "Press keys…" : keys }

    private func refresh() {
        setAccessibilityLabel(title)
        setAccessibilityValue(isRecording ? "recording, press the new keys" : "\(keys), click to change")
        needsDisplay = true
    }

    func tearDown() {
        cancelIfRecording()
        watchKeys(false)
    }

    func cancelIfRecording() {
        if isRecording { onCancel() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        NSColor.controlBackgroundColor.setFill()
        shape.fill()
        (isRecording ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        let text = NSAttributedString(string: shown, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.systemFontSize),
            .foregroundColor: isRecording ? NSColor.secondaryLabelColor : NSColor.labelColor,
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
    }

    override func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
    }

    override var focusRingMaskBounds: NSRect { bounds }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        onStart()
    }

    override func accessibilityPerformPress() -> Bool {
        window?.makeFirstResponder(self)
        onStart()
        return true
    }

    // Tab still moves focus, so the keyboard can leave a field that is waiting for a key.
    private func takes(_ event: NSEvent) -> Bool {
        isRecording && event.keyCode != 48 && window?.isKeyWindow == true && window?.firstResponder === self
    }

    // ⌘Q and the other menu shortcuts are handled before the window sees a key, so a recording field
    // listens ahead of the app and takes every key, recording ⌘Q instead of quitting.
    private func watchKeys(_ watching: Bool) {
        keyMonitor.map(NSEvent.removeMonitor)
        keyMonitor = nil
        guard watching else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let taken = MainActor.assumeIsolated { () -> Bool in
                guard let self, self.takes(event) else { return false }
                self.onKey(event)
                return true
            }
            return taken ? nil : event
        }
    }

    override func keyDown(with event: NSEvent) {
        if !isRecording, event.keyCode == 49 || event.keyCode == 36 {
            onStart()
        } else {
            super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        if !(event.keyCode == 49 || event.keyCode == 36) { super.keyUp(with: event) }
    }

    override func resignFirstResponder() -> Bool {
        cancelIfRecording()
        return super.resignFirstResponder()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        resignObserver.map(NotificationCenter.default.removeObserver)
        resignObserver = window.map { window in
            NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cancelIfRecording() }
            }
        }
    }
}
