import SwiftUI

struct SettingsView: View {
    @Environment(AppFlow.self) private var flow
    @State private var showsStaff = false

    static let showsStaffButton = false

    var body: some View {
        ZStack {
            ScreenBackdrop()

            VStack(spacing: 24) {
                PlaceholderContent(title: "설정", note: "앱 런칭 때 채워요")
                    .staffTrigger(isPresented: $showsStaff)

                Button("튜토리얼 다시 보기") {
                    if let id = flow.focusedRelationshipID ?? flow.relationships.first?.id {
                        TutorialGuide.shared.restart(relationshipID: id)
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(SosoColor.inkMain)

                if Self.showsStaffButton {
                    Button("스태프 메뉴") { showsStaff = true }
                        .font(.footnote)
                        .foregroundStyle(SosoColor.inkSub)
                }
            }
        }
        .sheet(isPresented: $showsStaff) { StaffPanel() }
    }
}

#Preview {
    SettingsView()
        .environment(AppFlow())
}
