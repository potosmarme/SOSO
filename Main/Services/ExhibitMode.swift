import SwiftUI
import Observation
import UIKit
import UIKit.UIGestureRecognizerSubclass

@Observable
final class ExhibitMode {
    static let shared = ExhibitMode()

    enum Role: String, CaseIterable {
        case off
        case tutorial
        case locked

        var label: String {
            switch self {
            case .off: return "끔"
            case .tutorial: return "A 튜토리얼"
            case .locked: return "B 잠금"
            }
        }
    }

    static let idleLimit: TimeInterval = 90
    static let warningLead: TimeInterval = 10
    static let activityPing: TimeInterval = 15

    var role: Role {
        didSet { UserDefaults.standard.set(role.rawValue, forKey: Self.roleKey) }
    }
    var isOn: Bool { role != .off }

    private(set) var isUnlocked: Bool {
        didSet { UserDefaults.standard.set(isUnlocked, forKey: Self.unlockedKey) }
    }
    private(set) var hasUnlockedPeer: Bool {
        didSet { UserDefaults.standard.set(hasUnlockedPeer, forKey: Self.peerUnlockedKey) }
    }

    private(set) var countdown: Int?

    private var lastLocal: Date = .distantPast
    private var lastPeer: Date = .distantPast
    private var lastPingSent: Date = .distantPast
    private var lastReset: Date = .now

    var onReset: (() -> Void)?

    private static let roleKey = "soso.exhibitRole"
    private static let unlockedKey = "soso.exhibitUnlocked"
    private static let peerUnlockedKey = "soso.exhibitPeerUnlocked"

    private init() {
        let defaults = UserDefaults.standard
        role = Role(rawValue: defaults.string(forKey: Self.roleKey) ?? "") ?? .off
        isUnlocked = defaults.bool(forKey: Self.unlockedKey)
        hasUnlockedPeer = defaults.bool(forKey: Self.peerUnlockedKey)
    }

    var showsLockScreen: Bool { role == .locked }

    func touched() {
        let now = Date.now
        lastLocal = now
        if countdown != nil { countdown = nil }
        guard isOn, now.timeIntervalSince(lastPingSent) >= Self.activityPing else { return }
        lastPingSent = now
        PeerLink.shared.send(SyncMessage(kind: .exhibitActivity, relationshipID: ""))
    }

    func tick() {
        guard isOn else {
            countdown = nil
            return
        }
        let lastActivity = max(lastLocal, lastPeer)
        guard lastActivity > lastReset else {
            countdown = nil
            return
        }
        let idle = Date.now.timeIntervalSince(lastActivity)
        if idle >= Self.idleLimit {
            countdown = nil
            resetBothPhones()
        } else if idle >= Self.idleLimit - Self.warningLead {
            countdown = Int((Self.idleLimit - idle).rounded(.up))
        } else if countdown != nil {
            countdown = nil
        }
    }

    func resetBothPhones() {
        PeerLink.shared.send(SyncMessage(kind: .exhibitReset, relationshipID: ""))
        resetThisPhone()
    }

    func resetThisPhone() {
        lastReset = .now
        lastLocal = .distantPast
        lastPeer = .distantPast
        countdown = nil
        isUnlocked = false
        hasUnlockedPeer = false
        onReset?()
        if role == .locked { TutorialGuide.shared.skip() }
    }

    func change(to newRole: Role) {
        role = newRole
        resetThisPhone()
    }

    func unlockPeer() {
        guard role == .tutorial else { return }
        print("[전시] B 잠금 풀기 신호 보냄")
        hasUnlockedPeer = true
        PeerLink.shared.send(SyncMessage(kind: .exhibitUnlock, relationshipID: ""))
    }

    func unlockHere() {
        isUnlocked = true
    }

    var isMakingPracticeRelationship: Bool {
        role == .tutorial && TutorialGuide.shared.step == .setup
    }

    func peerConnected() {
        if role == .tutorial, hasUnlockedPeer, !TutorialGuide.shared.isActive {
            PeerLink.shared.send(SyncMessage(kind: .exhibitUnlock, relationshipID: ""))
        }
    }

    func handle(_ message: SyncMessage) -> Bool {
        switch message.kind {
        case .exhibitActivity:
            lastPeer = .now
            if countdown != nil { countdown = nil }
            return true
        case .exhibitUnlock:
            print("[전시] 잠금 풀기 신호 받음")
            if role == .locked { isUnlocked = true }
            return true
        case .exhibitReset:
            if isOn, Date.now.timeIntervalSince(lastReset) > 10 { resetThisPhone() }
            return true
        default:
            return false
        }
    }

    private var recognizer: ActivityRecognizer?

    func installTouchWatcher() {
        guard recognizer == nil,
              let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows)
                .first(where: \.isKeyWindow)
        else { return }
        let watcher = ActivityRecognizer(target: nil, action: nil)
        watcher.cancelsTouchesInView = false
        watcher.delaysTouchesBegan = false
        watcher.delaysTouchesEnded = false
        watcher.delegate = watcher
        watcher.onTouch = { [weak self] in self?.touched() }
        window.addGestureRecognizer(watcher)
        recognizer = watcher
    }
}

final class ActivityRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    var onTouch: (() -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouch?()
        state = .failed
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}
