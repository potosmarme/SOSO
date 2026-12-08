import SwiftUI

struct HomeTopBar: View {
    let title: String
    let isRecording: Bool
    let ink: Color
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(ink)
                .contentTransition(.opacity)

            HStack {
                Button(action: onClose) {
                    Text("닫기")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .overlay(Capsule().stroke(ink.opacity(0.6), lineWidth: 1.5))
                }
                .opacity(isRecording ? 1 : 0)
                .allowsHitTesting(isRecording)

                Spacer()
            }
        }
        .frame(height: 44)
        .padding(.top, 8)
    }
}
