/// Releases the feeds once the panel has stayed closed for `timeout`, so a forgotten panel stops holding a web view's memory.
@MainActor
final class IdleUnloader {
    typealias Sleep = @Sendable (Duration) async throws -> Void

    static let defaultTimeout = Duration.seconds(15 * 60)

    private let timeout: Duration
    private let sleep: Sleep
    private let unload: @MainActor () -> Void
    private(set) var pending: Task<Void, Never>?

    init(timeout: Duration = defaultTimeout, sleep: @escaping Sleep = { try await Task.sleep(for: $0) }, unload: @escaping @MainActor () -> Void) {
        self.timeout = timeout
        self.sleep = sleep
        self.unload = unload
    }

    func panelClosed() {
        pending?.cancel()
        pending = Task { [timeout, sleep, unload] in
            try? await sleep(timeout)
            guard !Task.isCancelled else { return }
            unload()
        }
    }

    func panelOpening() {
        pending?.cancel()
        pending = nil
    }
}
