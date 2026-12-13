import Foundation

/// A defaults suite with a unique name that deletes its plist when released.
/// `removePersistentDomain` only empties the plist, and the daemon writes it back, so the file is deleted instead.
final class ScratchDefaults: UserDefaults, @unchecked Sendable {
    private let domain: String

    init() {
        domain = "ScratchDefaults-\(UUID())"
        super.init(suiteName: domain)!
    }

    deinit {
        let plist = URL.libraryDirectory.appending(path: "Preferences/\(domain).plist")
        try? FileManager.default.removeItem(at: plist)
    }
}
