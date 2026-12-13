import Foundation
import os
import ServiceManagement

protocol LoginItem {
    var status: SMAppService.Status { get }
    func register() throws
}

extension SMAppService: LoginItem {}

/// Launch at login starts on: the first launch registers the app once, and from then on only the Settings toggle changes it.
struct LaunchAtLoginDefault {
    static let key = "launchAtLoginDefaultApplied"

    let item: LoginItem
    let defaults: UserDefaults
    let appURL: URL

    func apply() {
        // A build run from Xcode or the tests would register the dev copy, and must leave the default for the installed app.
        guard !appURL.path.contains("/Build/Products/"), !defaults.bool(forKey: Self.key) else { return }
        // Marked before registering so a failure is not retried: the default never overrides what the user chose later.
        defaults.set(true, forKey: Self.key)
        guard item.status != .enabled else { return }
        do {
            try item.register()
        } catch {
            Logger(subsystem: "com.ibizabroker.bumareel", category: "launch-at-login")
                .error("Could not turn on launch at login: \(error.localizedDescription, privacy: .public)")
        }
    }
}

enum LaunchAtLogin {
    /// Returns an error message, or nil on success.
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}
