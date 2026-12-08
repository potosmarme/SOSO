import SwiftUI

enum EmotionTag: String, Codable, CaseIterable, Identifiable {
    case thanks
    case miss
    case cheer
    case daily
    case sorry
    case love
    case comfort

    var id: String { rawValue }

    var label: String {
        switch self {
        case .miss:   return "보고싶어"
        case .thanks: return "고마워"
        case .cheer:  return "화이팅"
        case .sorry:  return "미안해"
        case .love:   return "사랑해"
        case .daily:  return "일상"
        case .comfort: return "따뜻한 위로"
        }
    }

    var color: Color {
        switch self {
        case .miss:   return SosoColor.tagMiss
        case .thanks: return SosoColor.tagThanks
        case .cheer:  return SosoColor.tagCheer
        case .sorry:  return SosoColor.tagSorry
        case .love:   return SosoColor.tagLove
        case .daily:  return SosoColor.tagDaily
        case .comfort: return SosoColor.tagComfort
        }
    }
}

enum AlbumFolder: Hashable, Identifiable, CaseIterable {
    case main(EmotionTag)
    case custom

    static var allCases: [AlbumFolder] { EmotionTag.allCases.map { .main($0) } + [.custom] }

    var id: String {
        switch self {
        case .main(let tag): return tag.rawValue
        case .custom: return "custom"
        }
    }

    var label: String {
        switch self {
        case .main(let tag): return tag.label
        case .custom: return "나만의 태그"
        }
    }

    var color: Color {
        switch self {
        case .main(let tag): return tag.color
        case .custom: return SosoColor.tagCustom
        }
    }

    func contains(_ record: VoiceRecord) -> Bool {
        switch self {
        case .main(let tag): return record.mainTag == tag
        case .custom: return !record.customTags.isEmpty
        }
    }
}

enum CustomTagRule {
    static let maxCount = 4
    static let maxLength = 10
}
