import SwiftUI

struct CustomizeView: View {
    let relationshipID: String

    @Environment(AppFlow.self) private var flow

    @State private var draft: Appearance = .default
    @State private var tab: Tab = .character
    @Namespace private var tabIndicator

    enum Tab: String, CaseIterable {
        case character = "캐릭터"
        case background = "배경"
    }

    private var relationship: Relationship {
        flow.relationship(relationshipID) ?? Relationship.samples[0]
    }

    private var draftBackground: BackgroundOption {
        AppearanceCatalog.background(draft.backgroundID)
    }

    private var ink: Color { draftBackground.textColor }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    static let cardSize = CGSize(width: 255, height: 337)
    static let headerToCard: CGFloat = 48
    static let pickerHeight: CGFloat = 114

    private var hasChanges: Bool { draft != relationship.appearance }

    var body: some View {
        GeometryReader { proxy in
            let cardHeight = max(200, min(Self.cardSize.height, proxy.size.height - 54 - 78 - Self.headerToCard - 242))
            let cardWidth = cardHeight * Self.cardSize.width / Self.cardSize.height

            ZStack {
                BlurredBackdrop(background: draftBackground)

                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 20)

                    RelationshipCard(relationship: previewRelationship)
                        .frame(width: cardWidth, height: cardHeight)
                        .animation(.spring(duration: 0.35, bounce: 0.25), value: draft)
                        .padding(.top, Self.headerToCard)

                    Spacer(minLength: 8)

                    tabSwitcher
                        .padding(.bottom, 10)

                    Group {
                        switch tab {
                        case .character:
                            colorSection(selection: $draft.colorID)
                        case .background:
                            ScrollView(.horizontal) {
                                LazyHStack(spacing: 10) {
                                    ForEach(AppearanceCatalog.backgrounds) { option in
                                        backgroundTile(option)
                                    }
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                            }
                            .scrollIndicators(.hidden)
                            .frame(height: Self.pickerHeight)
                        }
                    }
                    .padding(.bottom, 10)

                    confirmButton
                        .padding(.horizontal, SosoCTAButton.sideInset)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: draft)
        .onAppear {
            draft = relationship.appearance
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    flow.cancelCustomize()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.7))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.white.opacity(0.75)))
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .frame(height: 44)

            VStack(spacing: 10) {
                Text(tab == .character ? "소곤이 색상을 골라 주세요" : "소곤이가 지낼 곳을 골라 주세요")
                    .sosoText(.title2Bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
                Text("\(relationship.name)\(withParticle(relationship.name)) 같이 꾸며요 · 바꾸면 \(relationship.name)에게도 똑같이 보여요")
                    .sosoText(.subheadRegular)
                    .opacity(0.7)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(width: Self.cardSize.width, height: 40)
            }
            .frame(height: 78)
            .foregroundStyle(ink)
            .animation(.easeInOut(duration: 0.2), value: tab)
        }
    }

    private var tabSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases, id: \.self) { item in
                Button {
                    withAnimation(.spring(duration: 0.3, bounce: 0.2)) { tab = item }
                } label: {
                    Text(item.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.black.opacity(tab == item ? 0.8 : 0.45))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if tab == item {
                                Capsule()
                                    .fill(Color.white)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                                    .matchedGeometryEffect(id: "indicator", in: tabIndicator)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(Color.white.opacity(0.5)))
        .frame(maxWidth: 240)
    }

    private func colorSection(selection: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(CharacterPalette.colors) { option in
                    colorSwatch(option, isSelected: selection.wrappedValue == option.id) {
                        selection.wrappedValue = option.id
                    }
                }
            }
        }
        .padding(12)
        .frame(height: Self.pickerHeight)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.7)))
        .padding(.horizontal, 16)
    }

    private func colorSwatch(_ option: CharacterColorOption, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(option.color)
                .frame(width: 40, height: 40)
                .overlay(Circle().stroke(Color.white, lineWidth: isSelected ? 3 : 0).padding(2))
                .overlay(Circle().stroke(Color.black.opacity(isSelected ? 0.7 : 0.08), lineWidth: isSelected ? 2 : 1))
                .scaleEffect(isSelected ? 1.08 : 1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.name)
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isSelected)
    }

    private func characterTile(_ option: CharacterOption) -> some View {
        let isSelected = draft.characterID == option.id
        return Button {
            draft.characterID = option.id
        } label: {
            VStack(spacing: 4) {
                CharacterView(character: option, size: 72, appearance: draft)
                    .scaleEffect(isSelected ? 1.06 : 1)
                Text(option.name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.black.opacity(0.65))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(isSelected ? 0.95 : 0.6)))
            .overlay(selectionRing(isSelected, cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isSelected)
    }

    private func backgroundTile(_ option: BackgroundOption) -> some View {
        let isSelected = draft.backgroundID == option.id
        return Button {
            draft.backgroundID = option.id
        } label: {
            CardBackground(background: option, fallbackColor: relationship.color)
                .frame(width: (Self.pickerHeight - 16) * 3 / 4, height: Self.pickerHeight - 16)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .bottom) {
                    Text(option.name)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.black.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.white.opacity(0.85)))
                        .padding(.bottom, 8)
                }
                .shadow(color: .black.opacity(isSelected ? 0.28 : 0), radius: isSelected ? 10 : 0, y: isSelected ? 5 : 0)
                .overlay(selectionRing(isSelected, cornerRadius: 16, showsStroke: false))
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isSelected)
    }

    private func selectionRing(_ isSelected: Bool, cornerRadius: CGFloat, showsStroke: Bool = true) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .stroke(ink, lineWidth: isSelected && showsStroke ? 2.5 : 0)
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white, Color.black.opacity(0.75))
                        .padding(6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
    }

    private var confirmButton: some View {
        SosoCTAButton(title: "이걸로 할게요", isEnabled: hasChanges) {
            flow.confirm(draft, for: relationshipID)
        }
    }

    private var previewRelationship: Relationship {
        var copy = relationship
        copy.appearance = draft
        copy.hasNewMessage = false
        return copy
    }

    private func withParticle(_ word: String) -> String {
        guard let last = word.unicodeScalars.last,
              (0xAC00...0xD7A3).contains(last.value) else { return "와" }
        return (last.value - 0xAC00) % 28 == 0 ? "와" : "과"
    }
}

#Preview {
    CustomizeView(relationshipID: "mom")
        .environment(AppFlow())
}
