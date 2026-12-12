import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(PanelSizeStore.key) private var size = PanelSize.medium
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchError: String?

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
                    launchError = LaunchAtLogin.set(enabled)
                    if launchError != nil { launchAtLogin = SMAppService.mainApp.status == .enabled }
                }
            if let launchError {
                Text(launchError).font(.caption).foregroundStyle(.red)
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
