import CoreGraphics
import Testing
@testable import Bum_a_Reel

struct NotchGeometryTests {
    let builtIn = CGRect(x: 88, y: -1107, width: 1710, height: 1107)

    var builtInNotch: CGRect? {
        NotchGeometry.notchRect(
            screenFrame: builtIn,
            safeAreaTop: 33.5,
            auxiliaryTopLeft: CGRect(x: 88, y: -33.5, width: 762.5, height: 33.5),
            auxiliaryTopRight: CGRect(x: 1035.5, y: -33.5, width: 762.5, height: 33.5)
        )
    }

    @Test func notchSitsBetweenTheAuxiliaryAreasAtTheTopEdge() {
        #expect(builtInNotch == CGRect(x: 850.5, y: -33.5, width: 185, height: 33.5))
    }

    @Test func screenWithoutSafeAreaHasNoNotch() {
        let notch = NotchGeometry.notchRect(screenFrame: CGRect(x: 0, y: 0, width: 1920, height: 1080), safeAreaTop: 0, auxiliaryTopLeft: nil, auxiliaryTopRight: nil)
        #expect(notch == nil)
    }

    @Test func mediumPanelHangsFromTheNotchCentredOnIt() throws {
        let notch = try #require(builtInNotch)
        let layout = NotchGeometry.layout(screenFrame: builtIn, notch: notch, size: .medium)
        #expect(layout.frame.maxY == builtIn.maxY)
        #expect(layout.frame.midX == notch.midX)
        #expect(layout.shapeWidth == 360 + 2 * NotchGeometry.shoulderRadius)
        #expect(layout.frame.width == layout.shapeWidth + 2 * NotchGeometry.sideInset)
        #expect(layout.frame.height == 640)
        #expect(layout.collapsedSize == notch.size)
        #expect(layout.notchHeight == 33.5)
    }

    @Test(arguments: PanelSize.allCases)
    func reelRunsBehindTheNotchAndClearsYouTubesMenuButton(size: PanelSize) throws {
        let notch = try #require(builtInNotch)
        let layout = NotchGeometry.layout(screenFrame: builtIn, notch: notch, size: size)
        let reelMaxX = layout.frame.midX + size.videoSize.width / 2
        let youTubeMenuButtonWidth: CGFloat = 48
        #expect(layout.frame.maxY == notch.maxY)
        #expect(layout.frame.height == size.videoSize.height)
        #expect(reelMaxX - notch.maxX >= youTubeMenuButtonWidth)
    }

    @Test(arguments: PanelSize.allCases)
    func everyPresetKeepsTheVideoAreaAtNineBySixteen(size: PanelSize) {
        #expect(size.videoSize.width * 16 == size.videoSize.height * 9)
    }

    @Test func screenWithoutNotchGetsAPillAtTopCentre() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let layout = NotchGeometry.layout(screenFrame: screen, notch: nil, size: .small)
        #expect(layout.frame.midX == 960)
        #expect(layout.frame.maxY == 1080)
        #expect(layout.collapsedSize == NotchGeometry.pillSize)
        #expect(layout.notchHeight == 0)
        #expect(layout.frame.height == PanelSize.small.videoSize.height)
    }
}
