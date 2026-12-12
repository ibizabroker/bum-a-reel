import SwiftUI

@main
struct BumAReelApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        Settings {
            Text("Settings")
                .padding()
        }
    }
}
