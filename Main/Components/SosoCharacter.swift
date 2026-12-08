import SwiftUI

struct CharacterColorOption: Identifiable, Hashable {
    let id: String
    let name: String
    let color: Color
}

enum CharacterPalette {
    static let defaultID = "ink"

    static let colors: [CharacterColorOption] = [
        CharacterColorOption(id: "peach",    name: "핑크",   color: Color(hex: 0x9E6B6E)),
        CharacterColorOption(id: "sky",      name: "하늘",   color: Color(hex: 0x79A2B2)),
        CharacterColorOption(id: "sage",     name: "초록",   color: Color(hex: 0x677C54)),
        CharacterColorOption(id: "ink",      name: "오리지널", color: Color(hex: 0x372F31)),
        CharacterColorOption(id: "mauve",    name: "연보라", color: Color(hex: 0x997189)),
        CharacterColorOption(id: "lavender", name: "보라",   color: Color(hex: 0x625471)),
        CharacterColorOption(id: "butter",   name: "노랑",   color: Color(hex: 0x996B20)),
        CharacterColorOption(id: "orange",   name: "오렌지", color: Color(hex: 0xE2874E))
    ]

    static func color(_ id: String) -> CharacterColorOption {
        colors.first(where: { $0.id == id })
            ?? colors.first(where: { $0.id == defaultID })!
    }
}

struct SosoCharacter: View {
    var color: Color = CharacterPalette.color(CharacterPalette.defaultID).color

    private enum Part: String, CaseIterable {
        case shadow, ear, body, head, face, phone, arm, hand
        var assetName: String { "soso_\(rawValue)" }
    }

    static let canvasRatio: CGFloat = 1526.0 / 1197.0

    var body: some View {
        ZStack {
            ForEach(Part.allCases, id: \.self) { part in
                layer(part)
            }
        }
        .aspectRatio(Self.canvasRatio, contentMode: .fit)
    }

    @ViewBuilder
    private func layer(_ part: Part) -> some View {
        switch part {
        case .ear, .body, .arm:
            tinted(part, color)
        default:
            Image(part.assetName)
                .resizable()
                .scaledToFit()
        }
    }

    private func tinted(_ part: Part, _ color: Color) -> some View {
        Image(part.assetName)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(color)
    }
}

struct SosoHead: View {
    var earColor: Color = CharacterPalette.color(CharacterPalette.defaultID).color

    private static let canvasW: CGFloat = 1526
    private static let canvasH: CGFloat = 1197
    private static let crop = CGRect(x: 0, y: 0, width: 1061, height: 800)

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / Self.crop.width
            let canvasWidth = Self.canvasW * scale
            let canvasHeight = Self.canvasH * scale
            let dx = (Self.canvasW / 2 - Self.crop.midX) * scale
            let dy = (Self.canvasH / 2 - Self.crop.midY) * scale

            ZStack {
                Image("soso_ear")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(earColor)
                Image("soso_head").resizable().scaledToFit()
                Image("soso_face").resizable().scaledToFit()
            }
            .frame(width: canvasWidth, height: canvasHeight)
            .offset(x: dx, y: dy)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .aspectRatio(Self.crop.width / Self.crop.height, contentMode: .fit)
    }
}

#Preview {
    HStack {
        SosoCharacter()
        SosoCharacter(color: CharacterPalette.color("peach").color)
    }
    .padding()
    .background(Color(red: 0.76, green: 0.85, blue: 0.93))
}
