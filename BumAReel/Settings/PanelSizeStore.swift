import Foundation

struct PanelSizeStore {
    static let key = "panelSize"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var current: PanelSize {
        get { defaults.string(forKey: Self.key).flatMap(PanelSize.init(rawValue:)) ?? .medium }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Self.key) }
    }
}

extension PanelSize {
    var label: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }
}
