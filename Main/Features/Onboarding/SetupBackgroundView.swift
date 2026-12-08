import SwiftUI

struct SetupBackgroundView: View {
    @Environment(AppFlow.self) private var flow

    @State private var selectedID: String?

    private let ids = AppearanceCatalog.backgrounds.map(\.id)

    private var currentID: String { selectedID ?? ids[0] }

    var body: some View {
        GeometryReader { proxy in
            let width = max(120, min(proxy.size.width * 0.6, (proxy.size.height - 340) / 1.6))

            SetupScaffold(
                title: "소곤이가 지낼 곳을\n선택해 주세요",
                caption: "캐릭터 꾸미기 메뉴에서\n배경도 언제든 변경할 수 있어요",
                onBack: { flow.backFromBackground(keeping: currentID) },
                onConfirm: { flow.finishSetup(backgroundID: currentID) }
            ) {
                VStack(spacing: 24) {
                    SetupCarousel(
                        ids: ids,
                        selection: $selectedID,
                        itemWidth: width,
                        itemHeight: width * 1.6,
                        spacing: 16
                    ) { id in
                        RelationshipCard(relationship: preview(backgroundID: id), nameTopRatio: 0.24)
                    }

                    PageDots(count: ids.count, current: ids.firstIndex(of: currentID) ?? 0)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selectedID)
        .onAppear {
            selectedID = flow.setupDraft?.appearance.backgroundID ?? ids.first
        }
    }

    private func preview(backgroundID: String) -> Relationship {
        let draft = flow.setupDraft
        return Relationship(
            id: "setup-preview-\(backgroundID)",
            name: draft?.name ?? "",
            tag: draft?.tag ?? .parent,
            hasNewMessage: false,
            appearance: Appearance(
                characterID: draft?.appearance.characterID ?? Appearance.default.characterID,
                backgroundID: backgroundID,
                colorID: draft?.appearance.colorID ?? CharacterPalette.defaultID
            )
        )
    }
}

#Preview {
    let flow = AppFlow()
    flow.beginSetup(name: "엄마", tag: .parent)
    flow.chooseCharacter("bunny")
    return SetupBackgroundView()
        .environment(flow)
}
