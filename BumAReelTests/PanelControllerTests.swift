import AppKit
import Foundation
import Testing
@testable import Bum_a_Reel

@MainActor
final class FakeReel: PanelReel {
    let source: ReelSource
    private(set) var commands: [ReelCommand] = []
    private(set) var focusCount = 0
    private(set) var pages: [String] = []
    var onLoginFinished: (() -> Void)?

    init(source: ReelSource) {
        self.source = source
    }

    func send(_ command: ReelCommand) { commands.append(command) }
    func applyStoredMute() { commands.append(.setMuted(MuteStore().isMuted)) }
    func focus() { focusCount += 1 }
    func showLogin(_ login: LoginOption) { pages.append(login.url.path()) }
    func showFeed() { pages.append("feed") }
}

extension ReelSource {
    static let second = ReelSource.fixture(id: "second")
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
    let panel = HeadlessPanel()
    let controller: PanelController
    private var completions: [() -> Void] = []

    init(sources: [ReelSource] = [.instagram], defaults: UserDefaults = ScratchDefaults(), shortcuts: ShortcutStore? = nil) {
        let reels = sources.map(FakeReel.init)
        self.reels = reels
        var record: (@escaping () -> Void) -> Void = { _ in }
        controller = PanelController(reels: reels, panel: panel, animator: { _, change, completion in
            change()
            record(completion)
        }, sleep: { _ in }, defaults: defaults, shortcuts: shortcuts ?? .scratch(sources: sources))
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
        #expect(harness.controller.model.loadedSources.isEmpty)
    }

    @Test func reopeningWhileClosingKeepsTheFeeds() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.controller.dismiss()
        harness.controller.toggle(on: PanelHarness.laptop)

        harness.finishAnimation(1)
        harness.finishAnimation(2)

        #expect(!harness.unloadIsArmed)
        #expect(harness.controller.model.loadedSources == ["instagram"])
    }

    @Test func loadsNoFeedUntilThePanelOpensAndThenOnlyTheSelectedOne() {
        let harness = PanelHarness(sources: [.instagram, .second])
        #expect(harness.controller.model.loadedSources.isEmpty)

        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(harness.controller.model.loadedSources == ["instagram"])
        #expect(harness.reels[0].focusCount == 1)
        #expect(harness.reels[1].commands.isEmpty)
    }

    @Test func switchingSourcePausesTheOldFeedAndPlaysAndFocusesTheNewOne() {
        let harness = PanelHarness(sources: [.instagram, .second])
        harness.controller.toggle(on: PanelHarness.laptop)
        let (instagram, second) = (harness.reels[0], harness.reels[1])

        harness.controller.select(.second)

        #expect(instagram.commands.last == .pause)
        #expect(second.commands == [.setMuted(MuteStore().isMuted), .resume])
        #expect(second.focusCount == 1)
        #expect(harness.controller.model.loadedSources == ["instagram", "second"])
    }

    @Test func reopeningPlaysOnlyTheSelectedFeed() {
        let harness = PanelHarness(sources: [.instagram, .second])
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.controller.select(.second)
        harness.controller.dismiss()
        harness.finishAnimation(1)
        let instagramCommands = harness.reels[0].commands

        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(harness.reels[0].commands == instagramCommands)
        #expect(harness.reels[1].commands.last == .resume)
    }

    @Test func opensOnTheRememberedSource() {
        let defaults = ScratchDefaults()
        SelectedSourceStore(defaults: defaults).id = "second"
        let harness = PanelHarness(sources: [.instagram, .second], defaults: defaults)

        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(harness.controller.model.selectedSource == .second)
        #expect(harness.controller.model.loadedSources == ["second"])
        #expect(harness.reels[0].commands.isEmpty)
    }

    @Test func fallsBackToTheFirstSourceWhenTheRememberedOneIsGone() {
        let defaults = ScratchDefaults()
        SelectedSourceStore(defaults: defaults).id = "removed"
        let harness = PanelHarness(sources: [.instagram, .second], defaults: defaults)

        #expect(harness.controller.model.selectedSource == .instagram)
    }

    @Test func selectingASourceRemembersIt() {
        let defaults = ScratchDefaults()
        let harness = PanelHarness(sources: [.instagram, .second], defaults: defaults)

        harness.controller.select(.second)

        #expect(SelectedSourceStore(defaults: defaults).id == "second")
    }

    @Test func commandDigitSwitchesThroughTheSameSelectPath() {
        let harness = PanelHarness(sources: [.instagram, .second])
        harness.controller.toggle(on: PanelHarness.laptop)
        let (instagram, second) = (harness.reels[0], harness.reels[1])

        let used = harness.controller.perform(KeyChord("2", .command))

        #expect(used)
        #expect(instagram.commands.last == .pause)
        #expect(second.commands == [.setMuted(MuteStore().isMuted), .resume])
        #expect(second.focusCount == 1)
        #expect(harness.controller.model.selectedSource == .second)
    }

    @Test(arguments: [KeyChord("2"), KeyChord("2", .shift), KeyChord("2", [.command, .shift]), KeyChord("a", .command), KeyChord("j")])
    func anyOtherKeyIsLeftToThePage(_ chord: KeyChord) {
        let harness = PanelHarness(sources: [.instagram, .second])
        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(!harness.controller.perform(chord))
        #expect(harness.controller.model.selectedSource == .instagram)
    }

    @Test func commandDigitPastTheLastSourceIsLeftToThePage() {
        let harness = PanelHarness(sources: [.instagram, .second])
        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(!harness.controller.perform(KeyChord("3", .command)))
        #expect(harness.controller.model.selectedSource == .instagram)
    }

    @Test func aReboundSourceKeySwitchesAndTheOldOneStops() throws {
        let shortcuts = ShortcutStore.scratch(sources: [.instagram, .second])
        try shortcuts.assign(KeyChord("t", [.control, .option]), keyCode: 17, to: .selectSource(.second))
        let harness = PanelHarness(sources: [.instagram, .second], shortcuts: shortcuts)
        harness.controller.toggle(on: PanelHarness.laptop)

        #expect(!harness.controller.perform(KeyChord("2", .command)))
        #expect(harness.controller.perform(KeyChord("t", [.control, .option])))
        #expect(harness.controller.model.selectedSource == .second)
    }

    @Test func escapeClosesThePanel() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)

        #expect(harness.controller.perform(KeyChord("escape")))
        #expect(harness.reels[0].commands.last == .pause)
    }

    private func openWithMediumSize(_ harness: PanelHarness) {
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.controller.model.storedSize = .medium
    }

    @Test func shrinksBackWhenTheLoginThatEnlargedThePanelFinishes() {
        let harness = PanelHarness()
        openWithMediumSize(harness)
        harness.controller.logIn(ReelSource.instagram.logins[0])
        #expect(harness.controller.model.size == .large)

        harness.reels[0].onLoginFinished?()

        #expect(harness.reels[0].pages == ["/accounts/login/", "feed"])
        #expect(harness.controller.model.size == .medium)
    }

    @Test func eachChosenLoginLoadsItsPageAndSwitchingKeepsTheLoginEnlargement() {
        let harness = PanelHarness(sources: [.tiktok])
        openWithMediumSize(harness)
        let phone = ReelSource.tiktok.logins[0], qrCode = ReelSource.tiktok.logins[1]

        harness.controller.logIn(qrCode)
        harness.controller.logIn(phone)
        #expect(harness.reels[0].pages == ["/login/qrcode", "/login/phone-or-email"])
        #expect(harness.controller.model.size == .large)

        harness.reels[0].onLoginFinished?()
        #expect(harness.controller.model.size == .medium)
    }

    @Test func staysEnlargedWhenAnotherSourceFinishesItsLogin() {
        let harness = PanelHarness(sources: [.instagram, .second])
        openWithMediumSize(harness)
        harness.controller.logIn(ReelSource.instagram.logins[0])

        harness.reels[1].onLoginFinished?()

        #expect(harness.reels[1].pages == ["feed"])
        #expect(harness.controller.model.size == .large)
    }

    @Test func theSettingsButtonClosesThePanelAndOpensSettings() {
        let harness = PanelHarness()
        var settingsOpened = false
        harness.controller.onOpenSettings = { settingsOpened = true }
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)

        harness.controller.openSettings()
        harness.finishAnimation(1)

        #expect(settingsOpened)
        #expect(harness.unloadIsArmed)
    }

    @Test func anotherAppWindowTakingKeyClosesThePanel() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)

        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: NSWindow())

        #expect(harness.reels[0].commands.last == .pause)
    }

    @Test func thePanelTakingKeyKeepsItOpen() {
        let harness = PanelHarness()
        harness.controller.toggle(on: PanelHarness.laptop)
        harness.finishAnimation(0)

        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: harness.panel)

        #expect(harness.reels[0].commands.last == .resume)
    }
}
