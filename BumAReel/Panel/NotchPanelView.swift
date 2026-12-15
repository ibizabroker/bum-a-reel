import SwiftUI

/// Why the panel shows the large preset instead of the stored size, if it does.
enum Enlargement: Equatable {
    case none
    case manual
    /// The login button of this source enlarged it, so its finished login shrinks it back.
    case login(ReelSource.ID)
}

@MainActor @Observable
final class NotchPanelModel {
    var layout = NotchGeometry.layout(screenFrame: .zero, notch: nil, size: .medium)
    var isExpanded = false
    var selectedSource = ReelSource.all[0]
    var storedSize = PanelSize.medium
    /// Temporarily shows the large preset, so login, 2FA and captcha pages fit.
    var enlargement = Enlargement.none
    /// Sources whose web view exists. A source loads the first time it is shown, and all unload after a long close.
    var loadedSources: Set<ReelSource.ID> = []

    var isEnlarged: Bool { enlargement != .none }
    var size: PanelSize { isEnlarged ? .large : storedSize }
    var canEnlarge: Bool { storedSize != .large }
}

struct NotchPanelView: View {
    let controller: PanelController

    var body: some View {
        let model = controller.model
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
            PanelHeader(controller: controller).frame(height: NotchGeometry.headerHeight)
            ReelStack(selected: model.selectedSource, loaded: model.loadedSources).frame(width: layout.frame.width - 2 * shoulder, height: layout.frame.height - layout.topInset - NotchGeometry.headerHeight)
        }
        .padding(.horizontal, shoulder)
        .frame(width: layout.frame.width, height: layout.frame.height)
        .opacity(model.isExpanded ? 1 : 0)
        .frame(width: width, height: height, alignment: .top)
        .background(.black)
        .clipShape(shape)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private struct PanelHeader: View {
    let controller: PanelController

    var body: some View {
        let model = controller.model
        let reel = ReelController.shared(for: model.selectedSource)
        HStack {
            HStack(spacing: 4) {
                ForEach(Array(ReelSource.all.enumerated()), id: \.element.id) { index, source in
                    Button {
                        controller.select(source)
                    } label: {
                        Image(systemName: source.iconSystemName)
                            .foregroundStyle(.white.opacity(source == model.selectedSource ? 1 : 0.4))
                            .frame(width: 24, height: 24)
                    }
                    .help(index < 9 ? "\(source.displayName) (⌘\(index + 1))" : source.displayName)
                    .accessibilityLabel(source.displayName)
                }
            }
            Spacer()
            if reel.loginState == .loggedOut {
                LogInControl(logins: model.selectedSource.logins, logIn: controller.logIn)
            }
            if model.canEnlarge {
                Button(action: controller.toggleEnlarged) {
                    Image(systemName: model.isEnlarged ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 24, height: 24)
                }
                .help(model.isEnlarged ? "Shrink" : "Expand for login")
            }
            Button(action: controller.openSettings) {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 24, height: 24)
            }
            .help("Settings")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }
}

/// A Log in button for a source with one way to log in, and a menu of the ways for a source with several.
private struct LogInControl: View {
    let logins: [LoginOption]
    let logIn: (LoginOption) -> Void

    var body: some View {
        Group {
            if let only = logins.first, logins.count == 1 {
                Button("Log in") { logIn(only) }
            } else {
                Menu("Log in") {
                    ForEach(logins, id: \.self) { login in
                        Button(login.title) { logIn(login) }
                    }
                }
                .menuStyle(.button)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(.black)
        .padding(.horizontal, 10)
        .frame(height: 22)
        .background(.white, in: Capsule())
    }
}

/// One web view per loaded source, kept alive so switching or closing never reloads a feed.
private struct ReelStack: View {
    let selected: ReelSource
    let loaded: Set<ReelSource.ID>

    var body: some View {
        ZStack {
            ForEach(ReelSource.all.filter { loaded.contains($0.id) }) { source in
                let isSelected = source == selected
                ReelView(source: source, isShown: isSelected)
                    .opacity(isSelected ? 1 : 0)
                    .allowsHitTesting(isSelected)
            }
        }
    }
}
