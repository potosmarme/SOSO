import SwiftUI

struct SetupIntroView: View {
    @Environment(AppFlow.self) private var flow

    @State private var appeared = false

    private var name: String { flow.setupDraft?.name ?? "" }

    private var character: CharacterOption {
        AppearanceCatalog.character(flow.setupDraft?.appearance.characterID ?? Appearance.default.characterID)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = min(227, proxy.size.height * 0.3)

            SetupScaffold(
                title: "\(name)의 목소리를 전해줄\n소곤이예요",
                caption: "소곤이의 색을 골라 볼까요?",
                buttonTitle: "색 고르기",
                onBack: { flow.backFromIntro() },
                onConfirm: { flow.continueFromIntro() }
            ) {
                VStack(spacing: 37) {
                    CharacterView(character: character, size: size, showsShadow: true, appearance: flow.setupDraft?.appearance)
                        .scaleEffect(appeared ? 1 : 0.9)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 16)

                    Text("소곤이의 실전화기는\n나와 \(name)의 사이를 이어줘요")
                        .sosoText(.subheadRegular)
                        .foregroundStyle(SosoColor.textGray)
                        .multilineTextAlignment(.center)
                        .opacity(appeared ? 1 : 0)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.3).delay(0.1)) {
                appeared = true
            }
        }
    }
}

#Preview {
    let flow = AppFlow()
    flow.beginSetup(name: "엄마", tag: .parent)
    return SetupIntroView()
        .environment(flow)
}
