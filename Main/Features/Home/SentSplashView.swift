import SwiftUI

struct PendingRecording: Identifiable {
    let id = UUID()
    let relationship: Relationship
    let fileURL: URL?
    let duration: TimeInterval
}

struct SentSplashView: View {
    let recording: PendingRecording
    let onFinish: () -> Void

    @State private var appeared = false

    private let showDuration: Duration = .seconds(1.8)

    private static let sentImageName = "sent_character"

    private static let imageWidth: CGFloat = 0.80
    private static let imageTop: CGFloat = 0.43

    private static let zoom: CGFloat = 1.42
    private static let leftEdge: CGFloat = -0.10
    private static let topEdge: CGFloat = 0.445

    private var character: CharacterOption {
        AppearanceCatalog.character(recording.relationship.appearance.characterID)
    }

    private var hasSentImage: Bool {
        UIImage(named: Self.sentImageName) != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                Color.white.ignoresSafeArea()

                characterLayer(w: w, h: h)
                    .offset(y: appeared ? 0 : h * 0.25)

                Text("사랑하는 \(recording.relationship.name)에게\n소소한 한마디가 전해졌어요")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(SosoColor.inkMain)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .position(x: w / 2, y: h * 0.31)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : -12)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: onFinish)
        .sensoryFeedback(.success, trigger: appeared)
        .task {
            withAnimation(.spring(duration: 0.55, bounce: 0.35)) { appeared = true }
            try? await Task.sleep(for: showDuration)
            onFinish()
        }
    }

    @ViewBuilder
    private func characterLayer(w: CGFloat, h: CGFloat) -> some View {
        if character.usesParts {
            let contentWidth = w * Self.imageWidth
            let canvasWidth = contentWidth * 1566.0 / 1521.0
            let scale = canvasWidth / 1566.0
            let canvasHeight = 1299.0 * scale
            SosoCharacter(color: recording.relationship.appearance.characterColor)
                .frame(width: canvasWidth, height: canvasHeight)
                .position(x: w - canvasWidth / 2 + 4 * scale,
                          y: h * Self.imageTop - 61 * scale + canvasHeight / 2)
        } else if hasSentImage {
            let width = w * Self.imageWidth
            Image(Self.sentImageName)
                .resizable()
                .scaledToFit()
                .frame(width: width)
                .position(x: w - width / 2,
                          y: h * Self.imageTop + width * (1196.0 / 1264.0) / 2)
        } else {
            let size = w * Self.zoom
            CharacterView(character: character, size: size, appearance: recording.relationship.appearance)
                .position(x: w * Self.leftEdge + size / 2, y: h * Self.topEdge + size / 2)
        }
    }
}

#Preview {
    SentSplashView(
        recording: PendingRecording(relationship: Relationship.samples[0], fileURL: nil, duration: 10),
        onFinish: {}
    )
}
