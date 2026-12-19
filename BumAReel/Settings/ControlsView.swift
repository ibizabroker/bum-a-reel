import SwiftUI

struct ControlsView: View {
    @State private var model: ControlsModel

    init(store: ShortcutStore) {
        _model = State(initialValue: ControlsModel(store: store))
    }

    var body: some View {
        Form {
            ForEach(ShortcutScope.allCases) { scope in
                Section(scope.title) {
                    ForEach(model.store.actions.filter { $0.scope == scope }) { action in
                        ShortcutRow(action: action, model: model)
                    }
                }
            }
            Section {
                HStack(spacing: 16) {
                    Text("The ↑ ↓ keys and a two-finger flick always change reels.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore Defaults") { model.restoreDefaults() }
                }
            }
        }
        .formStyle(.grouped)
        .onDisappear { model.cancel() }
    }
}

private struct ShortcutRow: View {
    let action: ShortcutAction
    let model: ControlsModel

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(action.title)
                if let note = model.note(for: action) {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(model.isRefused(action) ? Color.red : Color.secondary)
                }
            }
            Spacer(minLength: 0)
            if action.isEditable {
                ShortcutField(
                    title: action.title,
                    keys: model.store.chord(for: action)?.display ?? "Not set",
                    isRecording: model.recording == action,
                    onStart: { model.start(action) },
                    onKey: { model.receive(KeyChord(event: $0), keyCode: Int($0.keyCode), for: action) },
                    onCancel: { if model.recording == action { model.cancel() } }
                )
                .frame(width: 112, height: 22)
            } else {
                Text(model.store.chord(for: action)?.display ?? "")
                    .foregroundStyle(.secondary)
                    .frame(width: 112)
                    .accessibilityLabel("\(action.title), \(model.store.chord(for: action)?.display ?? ""), fixed")
            }
        }
    }
}
