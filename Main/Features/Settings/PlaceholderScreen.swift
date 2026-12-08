import SwiftUI

struct ScreenBackdrop: View {
    var body: some View {
        SosoColor.bgBase
            .ignoresSafeArea()
    }
}

struct PlaceholderContent: View {
    let title: String
    let note: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(SosoColor.inkMain)
            Text(note)
                .font(.footnote)
                .foregroundStyle(SosoColor.inkSub)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

struct PlaceholderScreen: View {
    let title: String
    let note: String

    var body: some View {
        ZStack {
            ScreenBackdrop()
            PlaceholderContent(title: title, note: note)
        }
    }
}
