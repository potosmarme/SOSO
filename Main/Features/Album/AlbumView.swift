import SwiftUI

struct AlbumView: View {
    @Environment(AppFlow.self) private var flow

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 38) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("앨범")
                                .font(.largeTitle.bold())
                                .foregroundStyle(SosoColor.inkMain)
                            Text("누구의 목소리를 꺼내 볼까요?")
                                .font(.subheadline)
                                .foregroundStyle(SosoColor.inkSub)
                        }
                        .padding(.top, 12)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(flow.relationships) { relationship in
                                NavigationLink(value: relationship.id) {
                                    AlbumRelationshipTile(
                                        relationship: relationship,
                                        count: AlbumData.receivedCount(for: relationship.id)
                                    )
                                }
                                .buttonStyle(.plain)
                                .tutorialTarget(.albumTile, cornerRadius: 24,
                                                enabled: relationship.id == TutorialGuide.shared.relationshipID)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                if let relationship = flow.relationship(id) {
                    RelationshipAlbumView(relationship: relationship)
                }
            }
        }
        .environment(\.colorScheme, .light)
    }
}

struct AlbumRelationshipTile: View {
    let relationship: Relationship
    let count: Int

    private var background: BackgroundOption {
        AppearanceCatalog.background(relationship.appearance.backgroundID)
    }

    var body: some View {
        VStack(spacing: 10) {
            CharacterView(
                character: AppearanceCatalog.character(relationship.appearance.characterID),
                size: 78,
                showsShadow: true,
                appearance: relationship.appearance
            )
            VStack(spacing: 3) {
                Text(relationship.name)
                    .font(.headline)
                Text(count > 0 ? "받은 목소리 \(count)개" : "아직 받은 목소리가 없어요")
                    .font(.caption)
                    .opacity(0.75)
            }
            .foregroundStyle(background.textColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background {
            CardBackground(background: background, fallbackColor: relationship.color)
                .blur(radius: 14)
                .overlay(Color.white.opacity(background.isDark ? 0.05 : 0.25))
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .contentShape(RoundedRectangle(cornerRadius: 24))
    }
}

#Preview {
    AlbumView()
        .environment(AppFlow())
}
