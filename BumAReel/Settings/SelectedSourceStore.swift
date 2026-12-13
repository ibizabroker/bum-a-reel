import Foundation

/// The source the user last picked, so the panel opens where they left off.
struct SelectedSourceStore {
    static let key = "selectedSource"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var id: ReelSource.ID? {
        get { defaults.string(forKey: Self.key) }
        nonmutating set { defaults.set(newValue, forKey: Self.key) }
    }
}
