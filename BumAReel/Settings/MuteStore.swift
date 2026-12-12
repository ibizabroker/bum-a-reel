import Foundation

/// The mute choice shared by every source. Unmuted until the user mutes, since opening the panel means watching.
struct MuteStore {
    static let key = "muted"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var isMuted: Bool {
        get { defaults.bool(forKey: Self.key) }
        nonmutating set { defaults.set(newValue, forKey: Self.key) }
    }
}
