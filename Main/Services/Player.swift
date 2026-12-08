import AVFoundation
import Observation

@Observable
final class Player {

    enum Status {
        case empty
        case ready
        case playing
        case paused
    }

    private(set) var status: Status = .empty
    private(set) var currentTime: TimeInterval = 0
    private(set) var duration: TimeInterval = 0
    private(set) var hasFinishedOnce = false

    var progress: Double {
        duration > 0 ? min(currentTime / duration, 1) : 0
    }

    private var audioPlayer: AVAudioPlayer?
    private var timerTask: Task<Void, Never>?

    func load(_ url: URL?) {
        stop()
        guard let url, let player = try? AVAudioPlayer(contentsOf: url) else {
            status = .empty
            return
        }
        player.prepareToPlay()
        audioPlayer = player
        duration = player.duration
        currentTime = 0
        hasFinishedOnce = false
        status = .ready
    }

    func togglePlay() async {
        switch status {
        case .playing:
            audioPlayer?.pause()
            stopTimer()
            status = .paused
        case .ready, .paused:
            await play()
        case .empty:
            break
        }
    }

    func stop() {
        audioPlayer?.stop()
        audioPlayer?.currentTime = 0
        stopTimer()
        currentTime = 0
        if audioPlayer != nil { status = .ready }
    }

    private func play() async {
        guard let player = audioPlayer else { return }

        try? await Task.detached {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        }.value

        if status == .ready { player.currentTime = 0 }
        guard player.play() else { return }
        status = .playing
        startTimer()
    }

    private func startTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self, let player = self.audioPlayer else { return }
                if player.isPlaying {
                    self.currentTime = player.currentTime
                } else {
                    self.currentTime = self.duration
                    self.hasFinishedOnce = true
                    self.status = .ready
                    self.timerTask = nil
                    return
                }
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }
}

enum SampleVoice {
    static func url(for relationship: Relationship) -> URL? {
        if let received = latestReceived(for: relationship.id) {
            return received
        }
        if let bundled = Bundle.main.url(forResource: "sample_\(relationship.tag.rawValue)", withExtension: "m4a") {
            return bundled
        }
        return latestRecording()
    }

    private static func latestReceived(for relationshipID: String) -> URL? {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: PeerLink.receivedFolder,
            includingPropertiesForKeys: [.creationDateKey]
        )) ?? []

        return files
            .filter { $0.pathExtension == "m4a" && $0.lastPathComponent.hasPrefix("\(relationshipID)__") }
            .max { a, b in
                let dateA = (try? a.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                let dateB = (try? b.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return dateA < dateB
            }
    }

    private static func latestRecording() -> URL? {
        let folder = URL.documentsDirectory.appending(path: "Recordings")
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.creationDateKey]
        )) ?? []

        return files
            .filter { $0.pathExtension == "m4a" }
            .max { a, b in
                let dateA = (try? a.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                let dateB = (try? b.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return dateA < dateB
            }
    }
}
