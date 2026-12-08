import Foundation
import Observation

@MainActor
@Observable
final class QuestionBank {
    static let shared = QuestionBank()

    enum Rotation {
        case perSend
        case everyTwoDays
    }

    static let rotation: Rotation = .perSend

    private var questions: [String: [String]] = [:]
    private var indices: [String: Int] = [:]

    private static let indicesKey = "soso.questionIndices"

    private init() {
        loadQuestions()
        indices = (UserDefaults.standard.dictionary(forKey: Self.indicesKey) as? [String: Int]) ?? [:]
    }

    func question(for relationship: Relationship) -> String {
        let list = list(for: relationship.tag)
        guard !list.isEmpty else { return "" }
        let index: Int
        switch Self.rotation {
        case .perSend:
            index = (indices[relationship.id] ?? 0) % list.count
        case .everyTwoDays:
            let days = Calendar.current.dateComponents([.day], from: Self.startDate, to: .now).day ?? 0
            index = (max(days, 0) / 2) % list.count
        }
        return list[index].replacingOccurrences(of: "{name}", with: relationship.name)
    }

    func advance(for relationshipID: String) {
        guard Self.rotation == .perSend else { return }
        indices[relationshipID, default: 0] += 1
        UserDefaults.standard.set(indices, forKey: Self.indicesKey)
    }

    func reset() {
        indices = [:]
        UserDefaults.standard.removeObject(forKey: Self.indicesKey)
    }

    private static let startDate: Date = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 1)) ?? .now

    private func list(for tag: RelationshipTag) -> [String] {
        if let fromFile = questions[tag.rawValue], !fromFile.isEmpty { return fromFile }
        return tag.topics
    }

    private func loadQuestions() {
        guard let url = Bundle.main.url(forResource: "questions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("[질문] questions.json을 못 읽어서 기본 질문을 써요")
            return
        }
        for (key, value) in object where !key.hasPrefix("_") {
            if let list = value as? [String] { questions[key] = list }
        }
    }
}
