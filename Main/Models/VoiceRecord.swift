import Foundation

struct VoiceRecord: Identifiable, Codable, Hashable {
    let id: String
    let relationshipID: String
    let isFromMe: Bool
    let date: Date
    let duration: TimeInterval
    var fileName: String? = nil
    var question: String? = nil

    var mainTag: EmotionTag? = nil
    var customTags: [String] = []
    var isHeard: Bool = true
}

@MainActor
enum AlbumData {
    static func records(for relationshipID: String) -> [VoiceRecord] {
        VoiceStore.shared.records(for: relationshipID)
    }

    static func receivedCount(for relationshipID: String) -> Int {
        records(for: relationshipID).filter { !$0.isFromMe && $0.mainTag != nil }.count
    }
}

extension VoiceRecord {
    static let samples: [VoiceRecord] = makeSamples()

    private static func makeSamples() -> [VoiceRecord] {
        let calendar = Calendar(identifier: .gregorian)
        let customPool = ["저녁메뉴", "출근길", "웃음", "날씨", "고양이", "주말", "시험", "산책", "커피"]
        let questions = ["오늘 수고했다는 한 마디", "요즘 어떤지 묻는 한 마디", "문득 생각난 한 마디"]
        let relationshipIDs = ["mom", "partner", "friend"]

        var result: [VoiceRecord] = []
        var seed = 0

        for (relIndex, relID) in relationshipIDs.enumerated() {
            for month in 8...11 {
                let days = [3, 7, 12, 16, 21, 26].filter { (($0 + month + relIndex) % 3) != 0 }
                for day in days {
                    seed += 1
                    guard month < 11 || day <= 18,
                          let date = calendar.date(from: DateComponents(
                            year: 2026, month: month, day: day,
                            hour: 9 + (seed % 12), minute: (seed * 7) % 60))
                    else { continue }

                    let isFromMe = seed % 3 == 0
                    let tags = EmotionTag.allCases
                    var record = VoiceRecord(
                        id: "sample-\(relID)-\(month)-\(day)",
                        relationshipID: relID,
                        isFromMe: isFromMe,
                        date: date,
                        duration: TimeInterval(8 + (seed * 13) % 50),
                        question: questions[seed % questions.count]
                    )
                    if !isFromMe {
                        record.mainTag = tags[(seed + relIndex) % tags.count]
                        let count = seed % 3
                        record.customTags = (0..<count).map { customPool[(seed + $0 * 4) % customPool.count] }
                    }
                    result.append(record)
                }
            }
        }
        return result
    }
}
