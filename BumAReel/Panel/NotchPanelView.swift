import SwiftUI

@MainActor @Observable
final class NotchPanelModel {
    var layout = NotchGeometry.layout(screenFrame: .zero, notch: nil, size: .medium)
    var isExpanded = false
    var selectedSource = ReelSource.all[0]
    var storedSize = PanelSize.medium
    /// Temporarily shows the large preset, so login, 2FA and captcha pages fit.
    var isEnlarged = false {
        didSet { if !isEnlarged { enlargedForLogin = false } }
    }
    var feedsLoaded = true
    /// Set when the login button enlarged the panel, so a finished login can shrink it back.
    var enlargedForLogin = false

    var size: PanelSize { isEnlarged ? .large : storedSize }
    var canEnlarge: Bool { storedSize != .large }
}

struct NotchPanelView: View {
    let model: NotchPanelModel
    let toggleEnlarged: () -> Void
    let setEnlarged: (Bool) -> Void

    var body: some View {
        let layout = model.layout
        let shoulder = NotchGeometry.shoulderRadius
        let width = model.isExpanded ? layout.frame.width : layout.collapsedSize.width + 2 * shoulder
        let height = model.isExpanded ? layout.frame.height : layout.collapsedSize.height
        let shape = NotchShape(
            shoulderRadius: shoulder,
            bottomRadius: model.isExpanded ? 28 : layout.collapsedSize.height / 3
        )

        VStack(spacing: 0) {
            Color.clear.frame(height: layout.topInset)
            PanelHeader(model: model, toggleEnlarged: toggleEnlarged, setEnlarged: setEnlarged).frame(height: NotchGeometry.headerHeight)
            ReelStack(selected: model.selectedSource, isLoaded: model.feedsLoaded).frame(width: layout.frame.width - 2 * shoulder, height: layout.frame.height - layout.topInset - NotchGeometry.headerHeight)
        }
        .padding(.horizontal, shoulder)
        .frame(width: layout.frame.width, height: layout.frame.height)
        .opacity(model.isExpanded ? 1 : 0)
        .frame(width: width, height: height, alignment: .top)
        .background(.black)
        .clipShape(shape)
        .onChange(of: ReelController.shared(for: model.selectedSource).loginState) { _, state in
            guard state == .loggedIn else { return }
            ReelController.shared(for: model.selectedSource).showFeed()
            if model.enlargedForLogin { setEnlarged(false) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private struct PanelHeader: View {
    @Bindable var model: NotchPanelModel
    let toggleEnlarged: () -> Void
    let setEnlarged: (Bool) -> Void

    var body: some View {
        let reel = ReelController.shared(for: model.selectedSource)
        HStack {
            HStack(spacing: 4) {
                ForEach(ReelSource.all) { source in
                    Button {
                        model.selectedSource = source
                    } label: {
                        Image(systemName: source.iconSystemName)
                            .foregroundStyle(.white.opacity(source == model.selectedSource ? 1 : 0.4))
                            .frame(width: 24, height: 24)
                    }
                    .help(source.displayName)
                }
            }
            Spacer()
            if reel.loginState == .loggedOut {
                Button("Log in") {
                    reel.showLogin()
                    guard model.canEnlarge, !model.isEnlarged else { return }
                    setEnlarged(true)
                    model.enlargedForLogin = true
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background(.white, in: Capsule())
            }
            if model.canEnlarge {
                Button(action: toggleEnlarged) {
                    Image(systemName: model.isEnlarged ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 24, height: 24)
                }
                .help(model.isEnlarged ? "Shrink" : "Expand for login")
            }
            Image(systemName: "gearshape.fill")
                .foregroundStyle(.white.opacity(0.7))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }
}

/// One web view per source, all kept alive while loaded so switching or closing never reloads a feed.
private struct ReelStack: View {
    let selected: ReelSource
    let isLoaded: Bool

    var body: some View {
        ZStack {
            ForEach(isLoaded ? ReelSource.all : []) { source in
                let isSelected = source == selected
                ReelView(source: source)
                    .opacity(isSelected ? 1 : 0)
                    .allowsHitTesting(isSelected)
            }
        }
    }
}
