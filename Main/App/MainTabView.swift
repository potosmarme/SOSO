import SwiftUI

enum HomeOverlay: Identifiable {
    case album, settings
    var id: Self { self }
}

struct MainTabView: View {
    @State private var overlay: HomeOverlay?

    var body: some View {
        HomeCarouselView(
            onOpenAlbum: { overlay = .album },
            onOpenSettings: { overlay = .settings }
        )
        .onChange(of: TutorialGuide.shared.step) { _, step in
            if step == .record, overlay != nil { overlay = nil }
        }
        .fullScreenCover(item: $overlay) { item in
            ZStack(alignment: .topTrailing) {
                switch item {
                case .album:    AlbumView()
                case .settings: SettingsView()
                }

                Button {
                    overlay = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(SosoColor.inkMain)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.white.opacity(0.9)))
                        .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 16)
                .padding(.top, 4)
                .accessibilityLabel("닫기")
            }
            .overlay {
                TutorialLayer(
                    steps: [.albumPick, .folder, .playRecord, .folderBack, .dial],
                    onButton: { step in
                        if step == .folderBack { TutorialGuide.shared.go(.dial) }
                    }
                )
            }
        }
    }
}
