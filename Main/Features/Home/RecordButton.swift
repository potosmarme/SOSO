import SwiftUI

struct RecordButton: View {
    let isRecording: Bool
    let color: Color
    let action: () -> Void

    private let baseSize: CGFloat = 94
    private let ringWidth: CGFloat = 7
    private let innerSize: CGFloat = 74
    private let recordingScale: CGFloat = 1.5

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(Color.white, lineWidth: ringWidth)
                Circle()
                    .fill(Color.white)
                    .frame(width: innerSize, height: innerSize)

                RoundedRectangle(cornerRadius: 5)
                    .fill(SosoColor.iconDark)
                    .frame(width: 22, height: 22)
                    .opacity(isRecording ? 1 : 0)
                    .scaleEffect(isRecording ? 1 : 0.5)
            }
            .frame(width: baseSize, height: baseSize)
            .contentShape(Circle())
            .scaleEffect(isRecording ? recordingScale : 1, anchor: .bottom)
        }
        .buttonStyle(.plain)
    }
}
