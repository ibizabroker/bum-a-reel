import CoreGraphics
import Foundation
import Testing
@testable import Bum_a_Reel

struct PanelSizeStoreTests {
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: "PanelSizeStoreTests-\(UUID())")!
    }

    @Test func defaultsToMedium() {
        #expect(PanelSizeStore(defaults: defaults).current == .medium)
    }

    @Test(arguments: PanelSize.allCases)
    func roundTripsEveryPreset(size: PanelSize) {
        PanelSizeStore(defaults: defaults).current = size
        #expect(PanelSizeStore(defaults: defaults).current == size)
    }

    @Test func fallsBackToMediumForAnUnknownValue() {
        defaults.set("huge", forKey: PanelSizeStore.key)
        #expect(PanelSizeStore(defaults: defaults).current == .medium)
    }

    @Test func largerPresetsProduceLargerPanels() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frames = PanelSize.allCases.map { NotchGeometry.layout(screenFrame: screen, notch: nil, size: $0).frame.size }
        #expect(frames[0].width < frames[1].width && frames[1].width < frames[2].width)
        #expect(frames[0].height < frames[1].height && frames[1].height < frames[2].height)
    }
}
