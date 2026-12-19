import Observation

/// Which row is waiting for a key, and why the last key was refused. The recorder views only report what they see.
@MainActor
@Observable
final class ControlsModel {
    let store: ShortcutStore
    private(set) var recording: ShortcutAction?
    private(set) var refusal: (action: ShortcutAction, message: String)?

    init(store: ShortcutStore) {
        self.store = store
    }

    func start(_ action: ShortcutAction) {
        recording = action
        refusal = nil
        store.setRecording(true)
    }

    /// Esc, a click elsewhere, another tab and a closed window all end up here, so the global shortcut always comes back.
    func cancel() {
        recording = nil
        refusal = nil
        store.setRecording(false)
    }

    /// A key pressed while `action` records. A plain Esc cancels, and any other key is saved or refused with a reason.
    func receive(_ chord: KeyChord?, keyCode: Int, for action: ShortcutAction) {
        guard recording == action else { return }
        guard let chord else {
            refusal = (action, ShortcutRefusal.unavailableKey.message)
            return
        }
        if chord == KeyChord("escape") {
            cancel()
            return
        }
        do {
            try store.assign(chord, keyCode: keyCode, to: action)
            cancel()
        } catch {
            refusal = (action, error.message)
        }
    }

    func restoreDefaults() {
        store.restoreDefaults()
        cancel()
    }

    func note(for action: ShortcutAction) -> String? {
        if let refusal, refusal.action == action { return refusal.message }
        return recording == action ? "Esc to cancel" : nil
    }

    func isRefused(_ action: ShortcutAction) -> Bool {
        refusal?.action == action
    }
}
