import Testing
@testable import Bum_a_Reel

struct PanelPhaseTests {
    @Test func toggleOpensThenClosesThroughTheAnimatedPhases() {
        let phases = [PanelEvent.toggle, .animationEnded, .toggle, .animationEnded]
            .reduce(into: [PanelPhase.closed]) { $0.append($0.last!.on($1)) }
        #expect(phases == [.closed, .opening, .open, .closing, .closed])
    }

    @Test func toggleMidAnimationReversesDirection() {
        #expect(PanelPhase.opening.on(.toggle) == .closing)
        #expect(PanelPhase.closing.on(.toggle) == .opening)
    }

    @Test func dismissClosesAVisiblePanelAndIgnoresAHiddenOne() {
        #expect(PanelPhase.open.on(.dismiss) == .closing)
        #expect(PanelPhase.opening.on(.dismiss) == .closing)
        #expect(PanelPhase.closing.on(.dismiss) == .closing)
        #expect(PanelPhase.closed.on(.dismiss) == .closed)
    }

    @Test func settledPhasesIgnoreAnimationEnd() {
        #expect(PanelPhase.open.on(.animationEnded) == .open)
        #expect(PanelPhase.closed.on(.animationEnded) == .closed)
    }
}
