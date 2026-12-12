import SwiftUI

@MainActor @Observable
final class NotchPanelModel {
    var layout = NotchGeometry.layout(screenFrame: .zero, notch: nil, size: .medium)
    var isExpanded = false
}

struct NotchPanelView<Video: View>: View {
    let model: NotchPanelModel
    let video: Video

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
            PanelHeader().frame(height: NotchGeometry.headerHeight)
            video.frame(width: layout.frame.width - 2 * shoulder, height: layout.frame.height - layout.topInset - NotchGeometry.headerHeight)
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
    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Circle().fill(.white).frame(width: 10, height: 10)
                Circle().strokeBorder(.white.opacity(0.35)).frame(width: 10, height: 10)
                Circle().strokeBorder(.white.opacity(0.35)).frame(width: 10, height: 10)
            }
            Spacer()
            Image(systemName: "gearshape.fill")
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 16)
    }
}

struct PanelPlaceholder: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 18)
            .fill(.white.opacity(0.06))
            .overlay {
                Image(systemName: "play.rectangle.on.rectangle")
                    .font(.system(size: 40))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding([.horizontal, .bottom], 8)
    }
}
