import ServiceManagement
import Sparkle
import SwiftUI

private enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "General"
    case controls = "Controls"

    var id: Self { self }
}

struct SettingsView: View {
    let updater: SPUUpdater
    let shortcuts: ShortcutStore
    @State private var tab = SettingsTab.general
    @AppStorage(PanelSizeStore.key) private var size = PanelSize.medium
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchError: String?
    @State private var checksForUpdates: Bool

    init(updater: SPUUpdater, shortcuts: ShortcutStore = .shared) {
        self.updater = updater
        self.shortcuts = shortcuts
        _checksForUpdates = State(initialValue: updater.automaticallyChecksForUpdates)
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Settings section", selection: $tab) {
                ForEach(SettingsTab.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 200)
            .padding(.top, 4)
            switch tab {
            case .general: general
            case .controls: ControlsView(store: shortcuts)
            }
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var general: some View {
        Form {
            Picker("Panel size", selection: $size) {
                ForEach(PanelSize.allCases, id: \.self) { Text($0.label) }
            }
            .pickerStyle(.segmented)
            Text("Applied the next time the panel opens.")
                .font(.caption)
                .foregroundStyle(.secondary)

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

            Section("Sources") {
                ForEach(ReelSource.all) { SourceDataRow(source: $0) }
            }
        }
        .formStyle(.grouped)
    }
}
