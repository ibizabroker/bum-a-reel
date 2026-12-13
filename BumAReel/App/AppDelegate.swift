import AppKit
import ServiceManagement
import Sparkle

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?
    private var hotkeyController: HotkeyController?
    private let panelController = PanelController()
    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        LaunchAtLoginDefault(item: SMAppService.mainApp, defaults: .standard, appURL: Bundle.main.bundleURL).apply()
        statusItemController = StatusItemController(updaterController: updaterController) { [panelController] screen in
            panelController.toggle(on: PanelScreen(screen))
        }
        panelController.onOpenSettings = { [statusItemController] in statusItemController?.openSettings() }
        hotkeyController = HotkeyController { [panelController] screen in
            panelController.toggle(on: PanelScreen(screen))
        }
        if UserDefaults.standard.bool(forKey: "BumAReelOpenOnLaunch"),
           let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main {
            panelController.toggle(on: PanelScreen(screen))
        }
    }
}

