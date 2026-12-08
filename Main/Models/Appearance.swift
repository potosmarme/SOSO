import SwiftUI

struct Appearance: Codable, Hashable {
    var characterID: String
    var backgroundID: String
    var colorID: String = CharacterPalette.defaultID

    init(characterID: String, backgroundID: String,
         colorID: String = CharacterPalette.defaultID) {
        self.characterID = characterID
        self.backgroundID = backgroundID
        self.colorID = colorID
    }

    private enum CodingKeys: String, CodingKey {
        case characterID, backgroundID, colorID
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        characterID = try c.decode(String.self, forKey: .characterID)
        backgroundID = try c.decode(String.self, forKey: .backgroundID)
        colorID = try c.decodeIfPresent(String.self, forKey: .colorID) ?? CharacterPalette.defaultID
    }

    var characterColor: Color { CharacterPalette.color(colorID).color }

    static let `default` = Appearance(characterID: "soso", backgroundID: AppearanceCatalog.backgrounds[0].id)
}

struct CharacterOption: Identifiable, Hashable {
    let id: String
    let name: String
    var imageName: String? = nil
    var symbol: String = "circle.fill"
    var usesParts: Bool = false
}

struct BackgroundOption: Identifiable, Hashable {
    let id: String
    let name: String
    var imageName: String? = nil
    var color: Color? = nil
    let isDark: Bool

    var textColor: Color {
        isDark ? SosoColor.bgBase : SosoColor.inkMain
    }
}

enum AppearanceCatalog {
    static let characters: [CharacterOption] = [
        CharacterOption(id: "soso",    name: "소곤이", imageName: "char_soso_front", usesParts: true),
        CharacterOption(id: "bear",   name: "곰",    imageName: "char_c_bear_front"),
        CharacterOption(id: "bunny",   name: "토끼",  imageName: "char_c_bunny_front"),
        CharacterOption(id: "chick",   name: "병아리", imageName: "char_c_chick_front"),
        CharacterOption(id: "cloud",   name: "구름",  imageName: "char_c_cloud_front"),
        CharacterOption(id: "dino",    name: "공룡",  imageName: "char_c_dino_front"),
        CharacterOption(id: "penguin", name: "펭귄",  imageName: "char_c_penguin_front")
    ]

    static let backgrounds: [BackgroundOption] = [
        BackgroundOption(id: "pink",         name: "벚꽃 언덕",   imageName: "bg_pink",         isDark: false),
        BackgroundOption(id: "skyblue",      name: "눈 마을",     imageName: "bg_skyblue",      isDark: false),
        BackgroundOption(id: "green",        name: "초록 숲",     imageName: "bg_green",        isDark: false),
        BackgroundOption(id: "original",     name: "구름 위",     imageName: "bg_original",     isDark: false),
        BackgroundOption(id: "light_purple", name: "무지개 구름", imageName: "bg_light_purple", isDark: false),
        BackgroundOption(id: "purple",       name: "밤 구름",     imageName: "bg_purple",       isDark: true),
        BackgroundOption(id: "yellow",       name: "해바라기 밭", imageName: "bg_yellow",       isDark: false),
        BackgroundOption(id: "orange",       name: "가을 숲",     imageName: "bg_orange",       isDark: false)
    ]

    private static let legacyBackgroundIDs: [String: String] = [
        "a_bear": "orange",
        "a_bunny": "purple",
        "b_bunny": "green",
        "b_chick": "pink",
        "b_cloud": "original",
        "b_dino": "yellow",
        "b_penguin": "skyblue",
        "a_cat": "light_purple",
        "a_dog": "green"
    ]

    static func character(_ id: String) -> CharacterOption {
        characters.first(where: { $0.id == id }) ?? characters[0]
    }

    static func background(_ id: String) -> BackgroundOption {
        let newID = legacyBackgroundIDs[id] ?? id
        return backgrounds.first(where: { $0.id == newID }) ?? backgrounds[0]
    }
}
