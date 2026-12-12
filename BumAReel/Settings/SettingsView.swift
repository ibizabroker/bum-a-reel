import KeyboardShortcuts
import ServiceManagement
import Sparkle
import SwiftUI

struct SettingsView: View {
    let updater: SPUUpdater
    @AppStorage(PanelSizeStore.key) private var size = PanelSize.medium
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchError: String?
    @State private var checksForUpdates: Bool

    init(updater: SPUUpdater) {
        self.updater = updater
        _checksForUpdates = State(initialValue: updater.automaticallyChecksForUpdates)
    }

    var body: some View {
        Form {
            Picker("Panel size", selection: $size) {
                ForEach(PanelSize.allCases, id: \.self) { Text($0.label) }
            }
            .pickerStyle(.segmented)
            Text("Applied the next time the panel opens.")
                .font(.caption)
                .foregroundStyle(.secondary)

            KeyboardShortcuts.Recorder("Toggle panel", name: .togglePanel)

            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, enabled in
                    // Resetting the toggle below fires this again, so skip a value that already matches.
                    guard enabled != (SMAppService.mainApp.status == .enabled) else { return }
                    launchError = LaunchAtLogin.set(enabled)
                    launchAtLogin = SMAppService.mainApp.status == .enabled
                }
            if let launchError {
                Text(launchError).font(.caption).foregroundStyle(.red)
            }

            Toggle("Check for updates automatically", isOn: $checksForUpdates)
                .onChange(of: checksForUpdates) { _, enabled in
                    updater.automaticallyChecksForUpdates = enabled
                }

            ForEach(ReelSource.all) { SourceDataRow(source: $0) }

            Text("Not affiliated with Instagram, YouTube or TikTok.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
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
