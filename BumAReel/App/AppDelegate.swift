import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?
    private var hotkeyController: HotkeyController?
    private let panelController = PanelController(video: PanelPlaceholder())

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemController = StatusItemController { [panelController] screen in
            panelController.toggle(on: screen)
        }
        hotkeyController = HotkeyController { [panelController] screen in
            panelController.toggle(on: screen)
        }
        if UserDefaults.standard.bool(forKey: "BumAReelOpenOnLaunch"),
           let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main {
            panelController.toggle(on: screen)
        }
    }
}
