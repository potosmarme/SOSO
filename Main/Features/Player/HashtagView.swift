import SwiftUI

struct HashtagView: View {
    let relationship: Relationship
    var buttonTitle: String = "답하기"
    let onBack: () -> Void
    let onConfirm: (_ mainTag: EmotionTag, _ customTags: [String]) -> Void

    @State private var mainTag: EmotionTag?
    @State private var customTags: [String] = []
    @State private var input = ""
    @FocusState private var isInputFocused: Bool

    private var name: String { relationship.name }

    private var character: CharacterOption {
        AppearanceCatalog.character(relationship.appearance.characterID)
    }

    private var cleanedInput: String {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasPrefix("#") { text.removeFirst() }
        return text.replacingOccurrences(of: " ", with: "")
    }

    private var canAddCustom: Bool {
        !cleanedInput.isEmpty
            && customTags.count < CustomTagRule.maxCount
            && !customTags.contains(cleanedInput)
    }

    var body: some View {
        ZStack {
            SosoColor.bgBase.ignoresSafeArea()
                .onTapGesture { isInputFocused = false }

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

                ScrollView {
                    VStack(spacing: 0) {
                        VStack(spacing: 0) {
                            characterArt
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, Top.characterX - 20)
                                .padding(.top, Top.characterTop - 44)

                            Text("\(name)의 목소리를 듣고\n어떤 마음이 들었나요?")
                                .font(.system(size: 20, weight: .bold))
                                .tracking(-0.26)
                                .lineSpacing(28 - 20 * 1.19)
                                .foregroundStyle(SosoColor.ctaDark)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.top, Top.characterToTitle + Top.titleHalfGap)

                            Text("마음 태그는 나만 볼 수 있어요. 하나 골라주세요.")
                                .font(.system(size: Top.subSize))
                                .tracking(-0.23)
                                .foregroundStyle(SosoColor.textSub767)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.top, Top.titleToSub + Top.titleHalfGap + Top.subHalfGap)
                        }

                        VStack(spacing: Tags.chipGap) {
                            ForEach(Self.tagRows.indices, id: \.self) { row in
                                HStack(spacing: Tags.chipGap) {
                                    ForEach(Self.tagRows[row]) { tag in
                                        mainTagChip(tag)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .tutorialTarget(.tagChips, cornerRadius: 0)
                        .padding(.top, Tags.subToChips)

                        customInput
                            .padding(.horizontal, Tags.inputSideInset - 20)
                            .tutorialTarget(.tagInput, cornerRadius: 0)
                            .padding(.top, Tags.chipsToInput)

                        if !customTags.isEmpty {
                            FlowLayout(spacing: 8) {
                                ForEach(customTags, id: \.self) { tag in
                                    customTagChip(tag)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Tags.inputSideInset - 20)
                            .padding(.top, 12)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)

                SosoCTAButton(title: buttonTitle, isEnabled: mainTag != nil) {
                    guard let mainTag else { return }
                    isInputFocused = false
                    onConfirm(mainTag, customTags)
                }
                .padding(.horizontal, SosoCTAButton.sideInset)
                .padding(.bottom, Tags.buttonBottom)
            }

            TutorialLayer(steps: [.tagMain, .tagCustom])
        }
        .sensoryFeedback(.selection, trigger: mainTag)
        .onChange(of: isInputFocused) { _, focused in
            if focused { TutorialGuide.shared.advance(from: .tagCustom, to: .tagging) }
        }
    }

    private enum Top {
        static let characterX: CGFloat = 124
        static let characterTop: CGFloat = 49
        static let characterHeight: CGFloat = 156
        static let characterToTitle: CGFloat = 28
        static let titleToSub: CGFloat = 5
        static let subSize: CGFloat = 13
        static let titleHalfGap: CGFloat = (28 - 20 * 1.19) / 2
        static let subHalfGap: CGFloat = (20 - 13 * 1.19) / 2
    }

    @ViewBuilder
    private var characterArt: some View {
        if character.usesParts {
            SosoCharacter(color: relationship.appearance.characterColor)
                .frame(width: Top.characterHeight * SosoCharacter.canvasRatio, height: Top.characterHeight)
        } else {
            CharacterView(character: character, size: Top.characterHeight,
                          showsShadow: true, appearance: relationship.appearance)
        }
    }

    private func sectionTitle(_ title: String, note: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(SosoColor.inkMain)
            Text(note)
                .font(.caption)
                .foregroundStyle(SosoColor.inkSub)
        }
    }

    private func mainTagChip(_ tag: EmotionTag) -> some View {
        let isOn = mainTag == tag
        return Button {
            mainTag = tag
            TutorialGuide.shared.advance(from: .tagMain, to: .tagCustom)
        } label: {
            Text("# \(tag.label)")
                .font(.system(size: Tags.chipFont, weight: .semibold))
                .foregroundStyle(isOn ? SosoColor.bgBase : SosoColor.ctaDark)
                .padding(.horizontal, Tags.chipPadding)
                .frame(height: Tags.chipHeight)
                .background(Capsule().fill(isOn ? SosoColor.ctaDark : SosoColor.chipOff))
                .scaleEffect(isOn ? 1.04 : 1)
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isOn)
    }

    private var customInput: some View {
        HStack(alignment: .center, spacing: Tags.inputToAdd) {
            VStack(spacing: Tags.textToLine) {
                HStack(spacing: Tags.hashToText) {
                    Text("#")
                        .font(.system(size: Tags.inputFont, weight: .bold))
                        .foregroundStyle(SosoColor.ctaDark)
                    TextField("", text: $input,
                              prompt: Text("나만의 태그를 입력해주세요.").foregroundColor(SosoColor.textTertiary))
                        .font(.system(size: Tags.inputFont))
                        .focused($isInputFocused)
                        .submitLabel(.done)
                        .onSubmit(addCustom)
                        .foregroundStyle(SosoColor.ctaDark)
                        .onChange(of: input) { _, newValue in
                            if newValue.count > CustomTagRule.maxLength + 1 {
                                input = String(newValue.prefix(CustomTagRule.maxLength + 1))
                            }
                        }
                }
                Rectangle()
                    .fill(SosoColor.underline)
                    .frame(height: Tags.lineHeight)
            }

            Button("추가", action: addCustom)
                .font(.system(size: Tags.inputFont))
                .foregroundStyle(canAddCustom ? SosoColor.ctaDark : SosoColor.textGray)
                .disabled(!canAddCustom)
                .offset(y: -(Tags.textToLine + Tags.lineHeight) / 2)
        }
        .disabled(customTags.count >= CustomTagRule.maxCount)
        .opacity(customTags.count >= CustomTagRule.maxCount ? 0.5 : 1)
    }

    private enum Tags {
        static let subToChips: CGFloat = 55
        static let chipHeight: CGFloat = 38
        static let chipPadding: CGFloat = 22
        static let chipFont: CGFloat = 17
        static let chipGap: CGFloat = 8
        static let chipsToInput: CGFloat = 82
        static let inputSideInset: CGFloat = 17
        static let inputFont: CGFloat = 17
        static let hashToText: CGFloat = 20
        static let textToLine: CGFloat = 6
        static let lineHeight: CGFloat = 1.3
        static let inputToAdd: CGFloat = 9
        static let buttonBottom: CGFloat = 0
    }

    private static let tagRows: [[EmotionTag]] = [
        [.thanks, .miss],
        [.cheer, .daily, .sorry],
        [.love, .comfort]
    ]

    private func customTagChip(_ tag: String) -> some View {
        HStack(spacing: 6) {
            Text("#\(tag)")
                .font(.subheadline.weight(.medium))
            Button {
                withAnimation(.spring(duration: 0.25)) {
                    customTags.removeAll { $0 == tag }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(SosoColor.ctaDark)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(SosoColor.chipOff))
        .transition(.scale.combined(with: .opacity))
    }

    private func addCustom() {
        guard canAddCustom else { return }
        withAnimation(.spring(duration: 0.3, bounce: 0.3)) {
            customTags.append(String(cleanedInput.prefix(CustomTagRule.maxLength)))
        }
        input = ""
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        for row in rows {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var y: CGFloat = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            var row = rows[rows.count - 1]
            let neededWidth = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if neededWidth > maxWidth, !row.indices.isEmpty {
                let nextY = row.y + row.height + spacing
                rows.append(Row(indices: [index], y: nextY, width: size.width, height: size.height))
            } else {
                row.indices.append(index)
                row.width = neededWidth
                row.height = max(row.height, size.height)
                rows[rows.count - 1] = row
            }
        }
        return rows
    }
}

#Preview {
    HashtagView(relationship: Relationship.samples[0], onBack: {}, onConfirm: { _, _ in })
}
