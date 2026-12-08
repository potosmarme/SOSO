import SwiftUI

struct SetupScaffold<Content: View>: View {
    let title: String
    let caption: String
    var buttonTitle: String = "선택"
    let onBack: () -> Void
    let onConfirm: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            SosoColor.bgBase.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(SosoColor.inkMain)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(.horizontal, 8)

                Text(title)
                    .sosoText(.title2Bold)
                    .foregroundStyle(SosoColor.ctaDark)
                    .multilineTextAlignment(.center)
                    .padding(.top, 13)

                Spacer(minLength: 20)
                content()
                Spacer(minLength: 20)

                Text(caption)
                    .sosoText(.caption2Regular)
                    .foregroundStyle(SosoColor.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 16)

                SetupPrimaryButton(title: buttonTitle, action: onConfirm)
                    .padding(.horizontal, SosoCTAButton.sideInset)
            }
        }
    }
}

struct SetupPrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        SosoCTAButton(title: title, action: action)
    }
}

struct SetupCarousel<Item: View>: View {
    let ids: [String]
    @Binding var selection: String?
    let itemWidth: CGFloat
    let itemHeight: CGFloat
    var spacing: CGFloat = 24
    @ViewBuilder let item: (String) -> Item

    var body: some View {
        GeometryReader { proxy in
            let sideMargin = max(0, (proxy.size.width - itemWidth) / 2)

            ScrollView(.horizontal) {
                LazyHStack(spacing: spacing) {
                    ForEach(ids, id: \.self) { id in
                        item(id)
                            .frame(width: itemWidth, height: itemHeight)
                            .scrollTransition(axis: .horizontal) { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.86)
                                    .opacity(phase.isIdentity ? 1 : 0.55)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, sideMargin, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selection)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
        .frame(height: itemHeight)
    }
}

struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                let isOn = index == current
                Capsule()
                    .fill(isOn ? SosoColor.dotGray : SosoColor.dotGray.opacity(0.3))
                    .frame(width: isOn ? 18 : 7, height: 7)
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.2), value: current)
    }
}
