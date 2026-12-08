import AVFoundation
import Observation

@Observable
final class Recorder {

    enum Status {
        case idle
        case preparing
        case recording
        case finished
    }

    private(set) var status: Status = .idle
    private(set) var elapsed: TimeInterval = 0
    private(set) var fileURL: URL?
    private(set) var permissionDenied = false
    let maxDuration: TimeInterval = 60

    private var audioRecorder: AVAudioRecorder?
    private var timerTask: Task<Void, Never>?

    func start() async {
        guard status == .idle || status == .finished else { return }
        status = .preparing

        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            permissionDenied = true
            status = .idle
            return
        }

        do {
            try await Task.detached {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                try session.setActive(true)
            }.value

            guard status == .preparing else { return }

            let url = try Self.makeFileURL()
            let recorder = try AVAudioRecorder(url: url, settings: Self.settings)
            guard recorder.record() else {
                status = .idle
                return
            }

            audioRecorder = recorder
            fileURL = url
            elapsed = 0
            status = .recording
            startTimer()
        } catch {
            print("녹음 시작 실패: \(error)")
            status = .idle
        }
    }

    func stop() {
        guard status == .recording, let recorder = audioRecorder else { return }
        elapsed = recorder.currentTime
        recorder.stop()
        stopTimer()
        audioRecorder = nil
        status = .finished
    }

    func discard() {
        audioRecorder?.stop()
        if let url = fileURL {
            try? FileManager.default.removeItem(at: url)
        }
        resetState()
    }

    func restart() async {
        if let url = fileURL {
            try? FileManager.default.removeItem(at: url)
        }
        fileURL = nil
        elapsed = 0
        await start()
    }

    func reset() {
        resetState()
    }

    private func resetState() {
        stopTimer()
        audioRecorder = nil
        fileURL = nil
        elapsed = 0
        status = .idle
    }

    private func startTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self, let recorder = self.audioRecorder else { return }
                self.elapsed = recorder.currentTime
                if self.elapsed >= self.maxDuration {
                    self.stop()
                    return
                }
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private static let settings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
        AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 1,
        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
    ]

    private static func makeFileURL() throws -> URL {
        let folder = URL.documentsDirectory.appending(path: "Recordings")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let name = "\(formatter.string(from: .now))_\(UUID().uuidString).m4a"

        return folder.appending(path: name)
    }
}
