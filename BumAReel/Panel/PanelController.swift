import AppKit
import SwiftUI

@MainActor
final class PanelController {
    private let panel = NotchPanel()
    private let model = NotchPanelModel()
    private var phase = PanelPhase.closed
    private var transition = 0
    private var monitors: [Any] = []

    init(video: some View) {
        let host = NSHostingView(rootView: NotchPanelView(model: model, video: video))
        host.sizingOptions = []
        panel.contentView = host
    }

    func toggle(on screen: NSScreen) {
        if phase == .closed { place(on: screen) }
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
            show()
            animate(expanded: true)
        case .closing:
            animate(expanded: false)
        case .closed:
            hide()
        case .open:
            break
        }
    }

    private func place(on screen: NSScreen) {
        let notch = NotchGeometry.notchRect(
            screenFrame: screen.frame,
            safeAreaTop: screen.safeAreaInsets.top,
            auxiliaryTopLeft: screen.auxiliaryTopLeftArea,
            auxiliaryTopRight: screen.auxiliaryTopRightArea
        )
        model.layout = NotchGeometry.layout(screenFrame: screen.frame, notch: notch, size: PanelSizeStore().current)
        panel.setFrame(model.layout.frame, display: false)
    }

    private func animate(expanded: Bool) {
        let id = transition
        let spring = Animation.spring(duration: expanded ? 0.45 : 0.3, bounce: expanded ? 0.2 : 0)
        withAnimation(spring, completionCriteria: .logicallyComplete) {
            model.isExpanded = expanded
        } completion: { [weak self] in
            guard let self, self.transition == id else { return }
            self.send(.animationEnded)
        }
    }

    private func show() {
        panel.orderFrontRegardless()
        panel.makeKey()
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

    private func hide() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        panel.orderOut(nil)
    }
}
