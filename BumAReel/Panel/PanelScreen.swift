import AppKit

/// The parts of a screen the panel's layout reads.
struct PanelScreen: Equatable {
    var frame: CGRect
    var notch: CGRect?
}

extension PanelScreen {
    init(_ screen: NSScreen) {
        frame = screen.frame
        notch = NotchGeometry.notchRect(
            screenFrame: screen.frame,
            safeAreaTop: screen.safeAreaInsets.top,
            auxiliaryTopLeft: screen.auxiliaryTopLeftArea,
            auxiliaryTopRight: screen.auxiliaryTopRightArea
        )
    }
}
