/// Releases the feeds once the panel has stayed closed for `timeout`, so a forgotten panel stops holding a web view's memory.
@MainActor
final class IdleUnloader {
    static let defaultTimeout = Duration.seconds(15 * 60)

    private let timeout: Duration
    private let unload: @MainActor () -> Void
    private var pending: Task<Void, Never>?

    init(timeout: Duration = defaultTimeout, unload: @escaping @MainActor () -> Void) {
        self.timeout = timeout
        self.unload = unload
    }

    func panelClosed() {
        pending?.cancel()
        pending = Task { [timeout, unload] in
            try? await Task.sleep(for: timeout)
            guard !Task.isCancelled else { return }
            unload()
        }
    }

    func panelOpening() {
        pending?.cancel()
        pending = nil
    }
}
