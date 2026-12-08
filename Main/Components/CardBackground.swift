import SwiftUI

struct CardBackground: View {
    let background: BackgroundOption
    let fallbackColor: Color
    var blurRadius: CGFloat = 0

    static let stageBlurRatio: CGFloat = 0.004

    static func stageBlur(for width: CGFloat) -> CGFloat {
        width * stageBlurRatio
    }

    var body: some View {
        if let imageName = background.imageName {
            Color.clear
                .overlay {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: blurRadius, opaque: true)
                }
                .clipped()
        } else {
            background.color ?? fallbackColor
        }
    }
}
