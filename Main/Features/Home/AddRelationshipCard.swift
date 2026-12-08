import SwiftUI

struct AddRelationshipCard: View {
    var ink: Color = .white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 26)
                    .fill(Color.white.opacity(0.18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26)
                            .stroke(ink.opacity(0.5), lineWidth: 1.5)
                    )

                VStack(spacing: 12) {
                    Image(systemName: "plus")
                        .font(.system(size: 36, weight: .semibold))
                    Text("새로운 관계 추가")
                        .font(.headline)
                }
                .foregroundStyle(ink.opacity(0.8))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
