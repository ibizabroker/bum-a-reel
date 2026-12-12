import AppKit
import Testing
@testable import Bum_a_Reel

@MainActor
final class FakeReel: PanelReel {
    let source: ReelSource
    private(set) var commands: [ReelCommand] = []

    init(source: ReelSource) {
        self.source = source
    }

    func send(_ command: ReelCommand) { commands.append(command) }
    func applyStoredMute() { commands.append(.setMuted(MuteStore().isMuted)) }
}

final class HeadlessPanel: NSPanel {
    override func orderFrontRegardless() {}
    override func makeKey() {}
}

@MainActor
final class PanelHarness {
    static let laptop = PanelScreen(frame: CGRect(x: 0, y: 0, width: 1512, height: 982), notch: CGRect(x: 662, y: 950, width: 188, height: 32))
    static let external = PanelScreen(frame: CGRect(x: 1512, y: 0, width: 1920, height: 1080), notch: nil)

    let reels: [FakeReel]
    let controller: PanelController
    private var completions: [() -> Void] = []

    init(sources: [ReelSource] = [.instagram]) {
        let reels = sources.map(FakeReel.init)
        self.reels = reels
        var record: (@escaping () -> Void) -> Void = { _ in }
        controller = PanelController(reels: reels, panel: HeadlessPanel(), animator: { _, change, completion in
            change()
            record(completion)
        }, sleep: { _ in })
        record = { [unowned self] in completions.append($0) }
    }

    /// Ends the animation started by the `index`th transition, whether or not a later one replaced it.
    func finishAnimation(_ index: Int) {
        completions[index]()
    }

    var unloadIsArmed: Bool { controller.idleUnloader.pending != nil }
}

@MainActor
struct PanelControllerTests {
    @Test func reopensOnTheRequestedScreenWhenToggledWhileClosing() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)
        harness.controller.dismiss()

        harness.controller.toggle(on: PanelHarness.external)

        #expect(harness.controller.model.layout.frame.midX == PanelHarness.external.frame.midX)
    }

    @Test func staysPlacedWhileOpenAndToggledFromAnotherScreen() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)

        harness.controller.toggle(on: PanelHarness.external)

        #expect(harness.controller.model.layout.frame.midX == PanelHarness.laptop.notch?.midX)
    }

    @Test func ignoresAnAnimationThatEndsAfterALaterTransition() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.controller.dismiss()

        harness.finishAnimation(0)
        #expect(!harness.unloadIsArmed)

        harness.finishAnimation(1)
        #expect(harness.unloadIsArmed)
    }

    @Test func unloadsTheFeedsOnlyOnceFullyClosed() async {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)
        harness.controller.dismiss()
        #expect(!harness.unloadIsArmed)

        harness.finishAnimation(1)
        await harness.controller.idleUnloader.pending?.value
        #expect(!harness.controller.model.feedsLoaded)
    }

    @Test func reopeningWhileClosingKeepsTheFeeds() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.controller.dismiss()
        harness.controller.toggle(on: PanelHarness.laptop)

        harness.finishAnimation(1)
        harness.finishAnimation(2)

        #expect(!harness.unloadIsArmed)
        #expect(harness.controller.model.feedsLoaded)
    }
}
