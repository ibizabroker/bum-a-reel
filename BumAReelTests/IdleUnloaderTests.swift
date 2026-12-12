import Testing
@testable import Bum_a_Reel

@MainActor
struct IdleUnloaderTests {
    private var unloads = Counter()
    private var waits = Recorder<Duration>()

    private func makeUnloader() -> IdleUnloader {
        IdleUnloader(timeout: .seconds(900), sleep: { [waits] in await waits.append($0) }) { [unloads] in unloads.value += 1 }
    }

    @Test func unloadsOnceClosedForTheTimeout() async {
        let unloader = makeUnloader()
        unloader.panelClosed()
        await unloader.pending?.value
        #expect(waits.values == [.seconds(900)])
        #expect(unloads.value == 1)
    }

    @Test func reopeningBeforeTheTimeoutKeepsTheFeeds() async {
        let unloader = makeUnloader()
        unloader.panelClosed()
        let wait = unloader.pending
        unloader.panelOpening()
        await wait?.value
        #expect(unloads.value == 0)
    }

    @Test func closingAgainRestartsTheTimeout() async {
        let unloader = makeUnloader()
        unloader.panelClosed()
        let first = unloader.pending
        unloader.panelClosed()
        await first?.value
        await unloader.pending?.value
        #expect(waits.values == [.seconds(900), .seconds(900)])
        #expect(unloads.value == 1)
    }
}

@MainActor
final class Counter {
    var value = 0
}

@MainActor
final class Recorder<Value> {
    private(set) var values: [Value] = []
    func append(_ value: Value) { values.append(value) }
}
