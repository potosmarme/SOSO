import SwiftUI

enum SosoColor {
    static let pointCoral = Color(hex: 0xEBAD95)
    static let pointDeep  = Color(hex: 0xA87C64)
    static let onPoint    = Color(hex: 0x4A443D)

    static let bgBase     = Color(hex: 0xFBF9F6)
    static let bgSurface  = Color(hex: 0xEFE8DD)
    static let lineBeige  = Color(hex: 0xDCD3C4)
    static let inkSub     = Color(hex: 0x756C62)
    static let inkMain    = Color(hex: 0x4A443D)
    static let iconDark   = Color(hex: 0x352E2E)
    static let homeIcon   = Color(hex: 0x868686)

    static let tagMiss    = Color(hex: 0xF5C1AC)
    static let tagThanks  = Color(hex: 0xF7DDA0)
    static let tagCheer   = Color(hex: 0xC2DFC8)
    static let tagSorry   = Color(hex: 0xB9D6EF)
    static let tagLove    = Color(hex: 0xD4C6EE)
    static let tagDaily   = Color(hex: 0xE6D8C3)
    static let tagComfort = Color(hex: 0xF2C6D3)
    static let tagCustom  = Color(hex: 0xC8AD98)

    static let albumCard     = Color(hex: 0xFAF6F3)
    static let albumChip     = Color(hex: 0xEDE9E6)
    static let albumChipDark = Color(hex: 0x8A8380)

    static let tabBar     = Color(hex: 0x5A4F56)
    static let dotGray    = Color(hex: 0x757575)
    static let plusIcon   = Color(hex: 0x646464)
    static let ctaDark    = Color(hex: 0x352F2E)
    static let ctaDisabled = Color(hex: 0xC9C5C4)
    static let textSub767 = Color(hex: 0x767676)
    static let chipOff    = Color(hex: 0xEFE9E9)
    static let underline  = Color(hex: 0xB0A5A5)
    static let textGray   = Color(hex: 0x999999)
    static let textTertiary = Color(hex: 0xB3ADB0)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
