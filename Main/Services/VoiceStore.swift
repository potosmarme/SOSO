import Foundation
import AVFoundation
import Observation

@MainActor
@Observable
final class VoiceStore {
    static let shared = VoiceStore()

    static var includesSamples: Bool {
        get { UserDefaults.standard.object(forKey: "soso.includesSamples") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "soso.includesSamples") }
    }

    private(set) var records: [VoiceRecord] = []

    private var didLoadSafely = false

    private static var recordsFile: URL { URL.documentsDirectory.appending(path: "voice_records.json") }
    private static var backupFile: URL { URL.documentsDirectory.appending(path: "voice_records.backup.json") }
    static var sentFolder: URL { URL.documentsDirectory.appending(path: "Recordings") }
    static var receivedFolder: URL { sentFolder.appending(path: "Received") }
    static var trashFolder: URL { sentFolder.appending(path: "Trash") }

    private static let orphanGrace: TimeInterval = 10 * 60
    private static let trashKeep: TimeInterval = 7 * 24 * 60 * 60

    private init() {
        load()
        cleanUpOrphans()
    }

    func records(for relationshipID: String) -> [VoiceRecord] {
        let saved = records.filter { $0.relationshipID == relationshipID }
        let samples = Self.includesSamples
            ? VoiceRecord.samples.filter { $0.relationshipID == relationshipID }
            : []
        return (saved + samples).sorted { $0.date > $1.date }
    }

    func nextToListen(for relationshipID: String) -> VoiceRecord? {
        let received = records.filter { $0.relationshipID == relationshipID && !$0.isFromMe && isPlayable($0) }
        if let unheard = received.filter({ !$0.isHeard }).min(by: { $0.date < $1.date }) {
            return unheard
        }
        return received.max(by: { $0.date < $1.date })
    }

    func hasUnheard(for relationshipID: String) -> Bool {
        records.contains { $0.relationshipID == relationshipID && !$0.isFromMe && !$0.isHeard && isPlayable($0) }
    }

    func fileURL(of record: VoiceRecord) -> URL? {
        guard let fileName = record.fileName else { return nil }
        return URL.documentsDirectory.appending(path: fileName)
    }

    func isPlayable(_ record: VoiceRecord) -> Bool {
        guard let url = fileURL(of: record) else { return false }
        return FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    @discardableResult
    func addSent(relationshipID: String, fileURL: URL, duration: TimeInterval, question: String?) -> URL {
        let id = UUID().uuidString
        let finalURL = Self.moveFile(fileURL, to: Self.sentFolder, id: id) ?? fileURL
        let record = VoiceRecord(
            id: id,
            relationshipID: relationshipID,
            isFromMe: true,
            date: .now,
            duration: duration,
            fileName: Self.relativePath(of: finalURL),
            question: question
        )
        records.append(record)
        save()
        return finalURL
    }

    @discardableResult
    func addReceived(relationshipID: String, fileURL: URL, question: String?) -> String {
        let id = UUID().uuidString
        let finalURL = Self.moveFile(fileURL, to: Self.receivedFolder, id: id) ?? fileURL
        var record = VoiceRecord(
            id: id,
            relationshipID: relationshipID,
            isFromMe: false,
            date: .now,
            duration: Self.duration(of: finalURL),
            fileName: Self.relativePath(of: finalURL),
            question: question
        )
        record.isHeard = false
        records.append(record)
        save()
        return id
    }

    @discardableResult
    func addTutorialVoice(relationshipID: String, question: String?) -> String? {
        let bundled = Bundle.main.url(forResource: "tutorial_voice", withExtension: "m4a")
        let latestSent = records.filter { $0.isFromMe && isPlayable($0) }
            .max(by: { $0.date < $1.date })
            .flatMap { fileURL(of: $0) }
        guard let source = bundled ?? latestSent else { return nil }

        let copy = Self.receivedFolder.appending(path: "incoming_\(UUID().uuidString).m4a")
        do {
            try FileManager.default.createDirectory(at: Self.receivedFolder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: copy)
        } catch {
            print("[기록장] 튜토리얼 목소리 넣기 실패: \(error)")
            return nil
        }
        return addReceived(relationshipID: relationshipID, fileURL: copy, question: question)
    }

    func markHeard(_ id: String) {
        guard let index = records.firstIndex(where: { $0.id == id }), !records[index].isHeard else { return }
        records[index].isHeard = true
        save()
    }

    func setTags(_ id: String, main: EmotionTag, custom: [String]) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        records[index].mainTag = main
        records[index].customTags = custom
        records[index].isHeard = true
        save()
    }

    @discardableResult
    func simulateReceived(relationshipID: String, question: String?) -> Bool {
        guard let latest = records.filter({ $0.isFromMe && isPlayable($0) }).max(by: { $0.date < $1.date }),
              let source = fileURL(of: latest) else { return false }

        let copy = Self.receivedFolder.appending(path: "incoming_\(UUID().uuidString).m4a")
        do {
            try FileManager.default.createDirectory(at: Self.receivedFolder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: copy)
        } catch {
            print("[기록장] 흉내 받기 실패: \(error)")
            return false
        }
        addReceived(relationshipID: relationshipID, fileURL: copy, question: question)
        return true
    }

    func removeAll() {
        records = []
        save()
    }

    func cleanUpOrphans() {
        guard didLoadSafely else {
            print("[기록장] 기록장을 못 읽어서 고아 파일 정리를 건너뛰어요")
            return
        }
        let fm = FileManager.default
        let referenced = Set(records.compactMap { $0.fileName.map { ($0 as NSString).lastPathComponent } })
        let now = Date.now
        var moved = 0

        for folder in [Self.sentFolder, Self.receivedFolder] {
            let files = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey])) ?? []
            for file in files where file.pathExtension == "m4a" {
                if referenced.contains(file.lastPathComponent) { continue }
                let values = try? file.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
                let touched = max(values?.creationDate ?? now, values?.contentModificationDate ?? now)
                if now.timeIntervalSince(touched) < Self.orphanGrace { continue }

                let stamp = Int(now.timeIntervalSince1970)
                let target = Self.trashFolder.appending(path: "\(stamp)__\(file.lastPathComponent)")
                do {
                    try fm.createDirectory(at: Self.trashFolder, withIntermediateDirectories: true)
                    try fm.moveItem(at: file, to: target)
                    moved += 1
                } catch {
                    print("[기록장] 고아 파일 옮기기 실패: \(file.lastPathComponent) \(error)")
                }
            }
        }

        var removed = 0
        let trashed = (try? fm.contentsOfDirectory(at: Self.trashFolder, includingPropertiesForKeys: nil)) ?? []
        for file in trashed {
            guard let stampText = file.lastPathComponent.components(separatedBy: "__").first,
                  let stamp = TimeInterval(stampText) else { continue }
            if now.timeIntervalSince1970 - stamp > Self.trashKeep {
                if (try? fm.removeItem(at: file)) != nil { removed += 1 }
            }
        }

        if moved > 0 || removed > 0 {
            print("[기록장] 고아 파일 \(moved)개 보관함으로, 오래된 보관 파일 \(removed)개 지움")
        }
    }

    private func load() {
        let fm = FileManager.default
        let mainExists = fm.fileExists(atPath: Self.recordsFile.path(percentEncoded: false))
        let backupExists = fm.fileExists(atPath: Self.backupFile.path(percentEncoded: false))

        if !mainExists && !backupExists {
            didLoadSafely = true
            return
        }
        if mainExists, let loaded = Self.decode(Self.recordsFile) {
            records = loaded
            didLoadSafely = true
            return
        }
        if backupExists, let loaded = Self.decode(Self.backupFile) {
            records = loaded
            didLoadSafely = true
            print("[기록장] 기록장을 못 읽어서 백업으로 되살렸어요 (\(loaded.count)개)")
            save()
            return
        }
        print("[기록장] 기록장과 백업을 모두 못 읽었어요. 파일 정리는 하지 않아요")
        let broken = URL.documentsDirectory.appending(path: "voice_records.broken_\(Int(Date.now.timeIntervalSince1970)).json")
        try? fm.copyItem(at: Self.recordsFile, to: broken)
    }

    private static func decode(_ url: URL) -> [VoiceRecord]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([VoiceRecord].self, from: data)
    }

    private func save() {
        do {
            let fm = FileManager.default
            if fm.fileExists(atPath: Self.recordsFile.path(percentEncoded: false)) {
                try? fm.removeItem(at: Self.backupFile)
                try? fm.copyItem(at: Self.recordsFile, to: Self.backupFile)
            }
            let data = try JSONEncoder().encode(records)
            try data.write(to: Self.recordsFile, options: .atomic)
        } catch {
            print("[기록장] 저장 실패: \(error)")
        }
    }

    private static func moveFile(_ url: URL, to folder: URL, id: String) -> URL? {
        let fm = FileManager.default
        let target = folder.appending(path: "\(id).m4a")
        do {
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            try fm.moveItem(at: url, to: target)
            return target
        } catch {
            print("[기록장] 파일 이름 바꾸기 실패: \(error)")
            return nil
        }
    }

    private static func relativePath(of url: URL) -> String {
        let base = URL.documentsDirectory.standardizedFileURL.path(percentEncoded: false)
        let full = url.standardizedFileURL.path(percentEncoded: false)
        guard full.hasPrefix(base) else { return url.lastPathComponent }
        return String(full.dropFirst(base.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private static func duration(of url: URL) -> TimeInterval {
        (try? AVAudioPlayer(contentsOf: url).duration) ?? 0
    }
}
