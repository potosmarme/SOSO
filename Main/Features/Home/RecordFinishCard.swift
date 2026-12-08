import SwiftUI

struct RecordFinishCard: View {
    let message: String
    let onRetake: () -> Void
    let onDone: () -> Void

    private enum Layout {
        static let width: CGFloat = 270
        static let radius: CGFloat = 14
        static let buttonHeight: CGFloat = 44
        static let dim: Double = 0
    }

    var body: some View {
        ZStack {
            Color.black.opacity(max(Layout.dim, 0.001))
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {}

            VStack(spacing: 0) {
                VStack(spacing: 4) {
                    Text("녹음이 끝났어요")
                        .font(.system(size: 17, weight: .semibold))
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(SosoColor.inkSub)
                }
                .foregroundStyle(SosoColor.inkMain)
                .padding(.vertical, 20)
                .padding(.horizontal, 16)

                Divider()

                HStack(spacing: 0) {
                    button("다시녹음", weight: .regular, action: onRetake)
                    Divider()
                    button("완료", weight: .semibold, action: onDone)
                }
                .frame(height: Layout.buttonHeight)
            }
            .frame(width: Layout.width)
            .environment(\.colorScheme, .light)
            .background(SosoColor.bgBase, in: RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
            .tutorialTarget(.finishCard, cornerRadius: Layout.radius)
        }
    }

    private func button(_ title: String, weight: Font.Weight, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: weight))
                .foregroundStyle(SosoColor.ctaDark)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
