import SwiftUI

struct SetupCharacterView: View {
    @Environment(AppFlow.self) private var flow

    @State private var colorID: String = CharacterPalette.defaultID
    @State private var bounce = 0

    private var appearance: Appearance {
        var value = flow.setupDraft?.appearance ?? .default
        value.colorID = colorID
        return value
    }

    private var character: CharacterOption {
        AppearanceCatalog.character(appearance.characterID)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = min(227, proxy.size.height * 0.3)

            SetupScaffold(
                title: "소곤이의 색을\n골라 주세요",
                caption: "꾸미기 메뉴에서 언제든 바꿀 수 있어요",
                onBack: { flow.backFromColor(keeping: colorID) },
                onConfirm: { flow.chooseColor(colorID) }
            ) {
                VStack(spacing: 36) {
                    CharacterView(character: character, size: size, showsShadow: true, appearance: appearance)
                        .scaleEffect(bounce % 2 == 0 ? 1 : 1.04)
                        .animation(.spring(duration: 0.3, bounce: 0.5), value: bounce)

                    palette
                }
            }
        }
        .sensoryFeedback(.selection, trigger: colorID)
        .onAppear {
            colorID = flow.setupDraft?.appearance.colorID ?? CharacterPalette.defaultID
        }
    }

    private var palette: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 16) {
            ForEach(CharacterPalette.colors) { option in
                let isOn = option.id == colorID
                Button {
                    guard !isOn else { return }
                    colorID = option.id
                    bounce += 1
                } label: {
                    Circle()
                        .fill(option.color)
                        .frame(width: 44, height: 44)
                        .overlay(Circle().stroke(Color.white, lineWidth: isOn ? 3 : 0).padding(2))
                        .overlay(Circle().stroke(SosoColor.ctaDark.opacity(isOn ? 0.8 : 0.08), lineWidth: isOn ? 2 : 1))
                        .scaleEffect(isOn ? 1.08 : 1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.name)
                .animation(.spring(duration: 0.3, bounce: 0.3), value: isOn)
            }
        }
        .padding(.horizontal, 36)
    }
}

#Preview {
    let flow = AppFlow()
    flow.beginSetup(name: "엄마", tag: .parent, colorID: "sage")
    return SetupCharacterView()
        .environment(flow)
}
