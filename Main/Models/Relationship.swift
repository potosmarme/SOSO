import SwiftUI

enum RelationshipTag: String, Codable, CaseIterable, Identifiable {
    case parent
    case partner
    case friend
    case sibling
    case child
    case grandparent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .parent:  return "부모님"
        case .partner: return "연인"
        case .friend:  return "친구"
        case .sibling: return "형제자매"
        case .child:       return "자녀"
        case .grandparent: return "조부모님"
        }
    }

    var color: Color {
        switch self {
        case .parent:  return Color(red: 0.76, green: 0.85, blue: 0.93)
        case .partner: return Color(red: 0.93, green: 0.90, blue: 0.70)
        case .friend:  return Color(red: 0.94, green: 0.84, blue: 0.80)
        case .sibling: return Color(red: 0.84, green: 0.80, blue: 0.93)
        case .child:       return Color(red: 0.93, green: 0.87, blue: 0.74)
        case .grandparent: return Color(red: 0.82, green: 0.86, blue: 0.78)
        }
    }

    var topics: [String] {
        switch self {
        case .parent:  return ["오늘 {name}에게\n수고했다는 한 마디"]
        case .partner: return ["오늘 {name}에게\n수고했다는 한 마디"]
        case .friend:  return ["오늘 {name}에게\n문득 생각난 한 마디"]
        case .sibling: return ["오늘 {name}에게\n요즘 어떤지 묻는 한 마디"]
        case .child:       return ["오늘 {name}에게\n수고했다는 한 마디"]
        case .grandparent: return ["오늘 {name}에게\n안부를 묻는 한 마디"]
        }
    }
}

struct Relationship: Identifiable, Hashable, Codable {
    let id: String
    var name: String
    var tag: RelationshipTag
    var hasNewMessage: Bool = false
    var appearance: Appearance = .default
    var isLinked: Bool = false
    var appearanceUpdatedAt: Date = .distantPast
    var isPractice: Bool = false

    var color: Color { tag.color }

    var topic: String {
        QuestionBank.shared.question(for: self)
    }
}

extension Relationship {
    private enum CodingKeys: String, CodingKey {
        case id, name, tag, hasNewMessage, appearance, isLinked, appearanceUpdatedAt, isPractice
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        tag = try c.decode(RelationshipTag.self, forKey: .tag)
        hasNewMessage = try c.decodeIfPresent(Bool.self, forKey: .hasNewMessage) ?? false
        appearance = try c.decodeIfPresent(Appearance.self, forKey: .appearance) ?? .default
        isLinked = try c.decodeIfPresent(Bool.self, forKey: .isLinked) ?? false
        appearanceUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .appearanceUpdatedAt) ?? .distantPast
        isPractice = try c.decodeIfPresent(Bool.self, forKey: .isPractice) ?? false
    }
}

extension Relationship {
    static let samples: [Relationship] = [
        Relationship(id: "mom", name: "엄마", tag: .parent, hasNewMessage: true,
                     appearance: Appearance(characterID: "soso", backgroundID: "orange"))
    ]
}
