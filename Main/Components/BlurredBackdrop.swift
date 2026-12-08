import SwiftUI

struct BlurredBackdrop: View {
    let background: BackgroundOption

    var body: some View {
        ZStack {
            CardBackground(background: background, fallbackColor: .black)
                .ignoresSafeArea()
                .blur(radius: 28)
                .scaleEffect(1.2)
                .id(background.id)
                .transition(.opacity)

            Color.black.opacity(background.isDark ? 0.25 : 0.06)
                .ignoresSafeArea()
        }
        .animation(.easeInOut(duration: 0.45), value: background.id)
        .allowsHitTesting(false)
    }
}
