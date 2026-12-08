import SwiftUI

struct CardSurface: View {
    let background: BackgroundOption
    let fallbackColor: Color
    var cornerRadius: CGFloat
    var inset: CGFloat
    var blurRadius: CGFloat = 0

    var body: some View {
        ZStack {
            if inset > 0 {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white)
            }

            CardBackground(background: background, fallbackColor: fallbackColor, blurRadius: blurRadius)
                .clipShape(RoundedRectangle(cornerRadius: max(0, cornerRadius - inset)))
                .padding(inset)
        }
    }
}

extension CardSurface {
    init(background: BackgroundOption, fallbackColor: Color, cardWidth: CGFloat) {
        self.init(background: background,
                  fallbackColor: fallbackColor,
                  cornerRadius: cardWidth * 0.1,
                  inset: 0,
                  blurRadius: CardBackground.stageBlur(for: cardWidth))
    }
}
