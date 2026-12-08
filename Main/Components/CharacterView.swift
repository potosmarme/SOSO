import SwiftUI

struct CharacterView: View {
    let character: CharacterOption
    var size: CGFloat = 90
    var showsShadow: Bool = false
    var appearance: Appearance? = nil

    var body: some View {
        Group {
            if character.usesParts {
                SosoCharacter(color: (appearance ?? .default).characterColor)
            } else if let imageName = character.imageName {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: character.symbol)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Color.white.opacity(0.9))
            }
        }
        .frame(width: size, height: size)
        .background(alignment: .bottom) {
            if showsShadow && !character.usesParts {
                Ellipse()
                    .fill(Color.black.opacity(0.14))
                    .frame(width: size * 0.62, height: size * 0.09)
                    .blur(radius: size * 0.025)
                    .offset(y: size * 0.03)
            }
        }
    }
}
