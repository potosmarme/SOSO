import SwiftUI

struct RelationshipPreset: Identifiable, Hashable {
    let id: String
    let title: String
    let caption: String
    let tag: RelationshipTag
    let earColorID: String

    static let all: [RelationshipPreset] = [
        .init(id: "mom",         title: "엄마",   caption: "바빠서 못 한\n안부를 목소리로",      tag: .parent,      earColorID: "sage"),
        .init(id: "dad",         title: "아빠",   caption: "쑥쓰러운 말도\n한마디씩",           tag: .parent,      earColorID: "lavender"),
        .init(id: "daughter",    title: "딸",     caption: "커가는 과정도\n목소리로 모아두기",    tag: .child,       earColorID: "butter"),
        .init(id: "son",         title: "아들",   caption: "커가는 과정도\n목소리로 모아두기",    tag: .child,       earColorID: "sky"),
        .init(id: "partner",     title: "연인",   caption: "지금 우리의 목소리를\n오래도록 남기기", tag: .partner,     earColorID: "peach"),
        .init(id: "grandparent", title: "조부모님", caption: "오래도록 듣고 싶은\n목소리를 지금",   tag: .grandparent, earColorID: "ink")
    ]
}

struct AddRelationshipView: View {
    @Environment(AppFlow.self) private var flow

    @State private var name = ""
    @State private var selected: RelationshipPreset?
    @State private var showsNamePopup = false
    @FocusState private var isNameFocused: Bool

    private var isInviteMode: Bool { flow.acceptingInvite != nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ZStack {
            selectScreen
                .ignoresSafeArea(.keyboard)
                .allowsHitTesting(!showsNamePopup)

            if showsNamePopup {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    Color.black.opacity(0.25)
                }
                .ignoresSafeArea()
                .onTapGesture { closePopup() }
                .transition(.opacity)

                namePopup
                    .padding(.horizontal, 28)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }

            TutorialLayer(
                steps: [.start],
                onButton: { _ in TutorialGuide.shared.begin() },
                onSecondary: { _ in
                    TutorialGuide.shared.skip()
                    ExhibitMode.shared.unlockPeer()
                }
            )
        }
        .animation(.spring(duration: 0.35, bounce: 0.15), value: showsNamePopup)
        .onAppear {
            if let draft = flow.setupDraft {
                name = draft.name
            }
        }
    }

    private var selectScreen: some View {
        ZStack(alignment: .top) {
            Color.white.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 12) {
                        Text(isInviteMode ? "초대해 준 사람은\n나에게 누구인가요?" : "목소리가 듣고 싶은\n사람을 골라주세요")
                            .font(.title2.bold())
                            .foregroundStyle(SosoColor.inkMain)
                            .multilineTextAlignment(.center)
                        Text(isInviteMode ? "소곤이와 배경은 상대가 고른 그대로 함께 써요" : "관계는 나중에 더 추가할 수 있어요")
                            .font(.subheadline)
                            .foregroundStyle(SosoColor.inkSub.opacity(0.8))
                    }
                    .padding(.top, 40)
                    .padding(.bottom, 24)

                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(RelationshipPreset.all) { preset in
                            presetCard(preset)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .scrollIndicators(.hidden)

            if !flow.isOnboarding || isInviteMode {
                HStack {
                    Button {
                        if isInviteMode { flow.cancelAcceptingInvite() } else { flow.cancelAddRelationship() }
                    } label: {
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
            }
        }
    }

    private func presetCard(_ preset: RelationshipPreset) -> some View {
        Button {
            open(preset)
        } label: {
            VStack(spacing: 10) {
                SosoHead(earColor: CharacterPalette.color(preset.earColorID).color)
                    .padding(.horizontal, 12)

                Text(preset.title)
                    .font(.title3.bold())
                    .foregroundStyle(SosoColor.inkMain)

                Text(preset.caption)
                    .font(.footnote)
                    .foregroundStyle(SosoColor.inkSub.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 22)
            .padding(.bottom, 26)
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: 6)
            )
            .contentShape(RoundedRectangle(cornerRadius: 28))
        }
        .buttonStyle(.plain)
    }

    private let popupBoxColor   = Color.white
    private let popupFieldColor = Color.gray.opacity(0.12)
    private let popupLine       = Color.gray
    private let popupLineWidth: CGFloat = 0

    private var namePopup: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("이름을 정해 주세요")
                    .font(.headline)
                    .foregroundStyle(SosoColor.inkMain)
                Text("카드에 보이는 이름이에요")
                    .font(.caption)
                    .foregroundStyle(SosoColor.inkSub)
            }

            TextField("예: 우리 \(selected?.title ?? "엄마")", text: $name)
                .focused($isNameFocused)
                .onAppear { isNameFocused = true }
                .submitLabel(.done)
                .onSubmit { confirmName() }
                .foregroundStyle(SosoColor.inkMain)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(popupFieldColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(popupLine, lineWidth: popupLineWidth)
                )

            HStack(spacing: 10) {
                Button {
                    closePopup()
                } label: {
                    Text("취소")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SosoColor.inkMain)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(popupFieldColor))
                        .overlay(Capsule().stroke(popupLine, lineWidth: popupLineWidth))
                }

                Button {
                    confirmName()
                } label: {
                    Text("완료")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(SosoColor.inkMain))
                        .overlay(Capsule().stroke(popupLine, lineWidth: popupLineWidth))
                }
                .disabled(trimmedName.isEmpty)
                .opacity(trimmedName.isEmpty ? 0.4 : 1)
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(popupBoxColor)
                .shadow(color: .black.opacity(0.12), radius: 20, x: 0, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(SosoColor.lineBeige, lineWidth: 0)
        )
    }

    private func open(_ preset: RelationshipPreset) {
        if selected != preset || trimmedName.isEmpty {
            name = preset.title
        }
        selected = preset
        showsNamePopup = true
    }

    private func closePopup() {
        isNameFocused = false
        showsNamePopup = false
    }

    private func confirmName() {
        guard !trimmedName.isEmpty, let selected else { return }
        isNameFocused = false
        if isInviteMode {
            flow.acceptInvite(name: trimmedName, tag: selected.tag)
        } else {
            flow.beginSetup(name: trimmedName, tag: selected.tag, colorID: selected.earColorID)
        }
    }
}

#Preview {
    AddRelationshipView()
        .environment(AppFlow())
}
