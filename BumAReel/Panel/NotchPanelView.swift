import SwiftUI

/// Why the panel shows the large preset instead of the stored size, if it does.
enum Enlargement: Equatable {
    case none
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
        let width = model.isExpanded ? layout.shapeWidth : layout.collapsedSize.width + 2 * shoulder
        let height = model.isExpanded ? layout.frame.height : layout.collapsedSize.height
        let shape = NotchShape(
            shoulderRadius: shoulder,
            bottomRadius: model.isExpanded ? 28 : layout.collapsedSize.height / 3
        )

        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                Color.clear.frame(height: layout.topInset)
                ReelStack(selected: model.selectedSource, loaded: model.loadedSources).frame(width: layout.shapeWidth - 2 * shoulder, height: layout.frame.height - layout.topInset)
            }
            .padding(.horizontal, shoulder)
            .frame(width: layout.shapeWidth, height: layout.frame.height)
            .opacity(model.isExpanded ? 1 : 0)
            .frame(width: width, height: height, alignment: .top)
            .background(.black)
            .clipShape(shape)
            SideButtons(controller: controller)
                .padding(.top, layout.topInset + NotchGeometry.sideButtonGap)
                .opacity(model.isExpanded ? 1 : 0)
                .allowsHitTesting(model.isExpanded)
        }
        .frame(width: layout.frame.width, height: layout.frame.height, alignment: .top)
    }
}

/// The source buttons on the left of the panel, and Settings and Log in on the right.
private struct SideButtons: View {
    let controller: PanelController

    var body: some View {
        let model = controller.model
        let reel = ReelController.shared(for: model.selectedSource)
        HStack(alignment: .top) {
            VStack(spacing: NotchGeometry.sideButtonGap) {
                ForEach(Array(ReelSource.all.enumerated()), id: \.element.id) { index, source in
                    SideButton(
                        icon: Image(source.iconAsset).resizable().scaledToFit().frame(width: 20, height: 20),
                        label: source.displayName,
                        hint: index < 9 ? "\(source.displayName) (⌘\(index + 1))" : source.displayName,
                        isSelected: source == model.selectedSource
                    ) { controller.select(source) }
                }
            }
            Spacer()
            VStack(spacing: NotchGeometry.sideButtonGap) {
                SideButton(icon: Image(systemName: "gearshape.fill").font(.system(size: 17, weight: .medium)), label: "Settings", hint: "Settings", action: controller.openSettings)
                if reel.loginState == .loggedOut {
                    LogInControl(logins: model.selectedSource.logins, logIn: controller.logIn)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, NotchGeometry.sideButtonGap)
    }
}

/// A round black button with a white icon, lit while hovered and ringed while it names the shown source.
private struct SideButton<Icon: View>: View {
    let icon: Icon
    let label: String
    let hint: String
    var isSelected = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            icon
                .foregroundStyle(.white.opacity(isSelected || isHovered ? 1 : 0.55))
                .frame(width: NotchGeometry.sideButtonSize, height: NotchGeometry.sideButtonSize)
                .background(isHovered ? Color(white: 0.16) : .black, in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(isSelected ? 0.4 : 0), lineWidth: 1.5))
        }
        .onHover { isHovered = $0 }
        .help(hint)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A round Log in button for a source with one way to log in, and a menu of the ways for a source with several.
private struct LogInControl: View {
    let logins: [LoginOption]
    let logIn: (LoginOption) -> Void

    var body: some View {
        Group {
            if let only = logins.first, logins.count == 1 {
                Button { logIn(only) } label: { icon }
            } else {
                Menu {
                    ForEach(logins, id: \.self) { login in
                        Button(login.title) { logIn(login) }
                    }
                } label: { icon }
                .menuStyle(.button)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .help("Log in")
        .accessibilityLabel("Log in")
    }

    private var icon: some View {
        Image(systemName: "person.crop.circle.badge.plus")
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(.black)
            .frame(width: NotchGeometry.sideButtonSize, height: NotchGeometry.sideButtonSize)
            .background(.white, in: Circle())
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
