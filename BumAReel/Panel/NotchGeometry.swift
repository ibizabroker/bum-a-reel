import CoreGraphics

enum PanelSize: String, CaseIterable, Sendable {
    case small, medium, large

    var videoSize: CGSize {
        switch self {
        case .small: CGSize(width: 288, height: 512)
        case .medium: CGSize(width: 360, height: 640)
        case .large: CGSize(width: 432, height: 768)
        }
    }
}

/// Screen-space layout for the panel. All rects use AppKit's global coordinates (origin bottom-left).
struct NotchLayout: Equatable, Sendable {
    var frame: CGRect
    /// The width of the black shape, shoulders included, centred in `frame`. The rest of `frame` is room for the side buttons.
    var shapeWidth: CGFloat
    /// The collapsed shape: the notch itself, or a small pill at the top centre of a screen without one.
    var collapsedSize: CGSize
    /// Height kept clear at the top so content never sits under the notch or menu bar.
    var topInset: CGFloat
}

enum NotchGeometry {
    static let sideButtonSize: CGFloat = 40
    static let sideButtonGap: CGFloat = 8
    /// Room on each side of the shape for the round buttons, with a gap either side of them.
    static let sideInset = sideButtonSize + 2 * sideButtonGap
    static let shoulderRadius: CGFloat = 10
    static let pillSize = CGSize(width: 120, height: 24)

    static func notchRect(screenFrame: CGRect, safeAreaTop: CGFloat, auxiliaryTopLeft: CGRect?, auxiliaryTopRight: CGRect?) -> CGRect? {
        guard safeAreaTop > 0, let left = auxiliaryTopLeft, let right = auxiliaryTopRight else { return nil }
        let minX = screenFrame.minX + left.width
        let maxX = screenFrame.maxX - right.width
        guard maxX > minX else { return nil }
        return CGRect(x: minX, y: screenFrame.maxY - safeAreaTop, width: maxX - minX, height: safeAreaTop)
    }

    static func layout(screenFrame: CGRect, notch: CGRect?, size: PanelSize) -> NotchLayout {
        let video = size.videoSize
        let collapsed = notch?.size ?? pillSize
        let topInset = notch?.height ?? 0
        let contentWidth = max(video.width, collapsed.width)
        let shapeFullWidth = contentWidth + 2 * shoulderRadius
        let width = shapeFullWidth + 2 * sideInset
        let height = topInset + video.height
        let midX = notch?.midX ?? screenFrame.midX
        let frame = CGRect(x: midX - width / 2, y: screenFrame.maxY - height, width: width, height: height)
        return NotchLayout(frame: frame, shapeWidth: shapeFullWidth, collapsedSize: collapsed, topInset: topInset)
    }
}
