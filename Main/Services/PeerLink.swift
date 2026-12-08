import Foundation
import MultipeerConnectivity
import Observation
import UIKit

@Observable
final class PeerLink: NSObject {

    static let shared = PeerLink()

    private static let serviceType = "soso-voice"

    private(set) var connectedNames: [String] = []
    private(set) var isSending = false
    private(set) var lastEvent: String?

    var isConnected: Bool { !connectedNames.isEmpty }

    var onReceive: ((_ relationshipID: String) -> String?)?

    var onMessage: ((SyncMessage) -> Void)?
    var onConnected: (() -> Void)?

    nonisolated(unsafe) private let myPeerID: MCPeerID
    nonisolated(unsafe) private let session: MCSession
    nonisolated(unsafe) private let advertiser: MCNearbyServiceAdvertiser
    nonisolated(unsafe) private let browser: MCNearbyServiceBrowser

    private var isRunning = false
    private var isConnecting = false
    private var eventClearTask: Task<Void, Never>?

    private override init() {
        let suffixKey = "soso.peerSuffix"
        let suffix = UserDefaults.standard.string(forKey: suffixKey) ?? {
            let new = String(UUID().uuidString.prefix(4))
            UserDefaults.standard.set(new, forKey: suffixKey)
            return new
        }()
        myPeerID = MCPeerID(displayName: "\(UIDevice.current.name)-\(suffix)")
        session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .none)
        advertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: Self.serviceType)
        browser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: Self.serviceType)
        super.init()
        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        advertiser.startAdvertisingPeer()
        browser.startBrowsingForPeers()
        print("[연동] 찾기 시작: \(myPeerID.displayName)")
        scheduleRetry(after: 15)
    }

    func restartDiscovery() {
        guard isRunning else { return start() }
        let targets = nearbyPeersSnapshot().filter {
            !session.connectedPeers.contains($0) && myPeerID.displayName < $0.displayName
        }
        print("[연동] 다시 초대: \(targets.map(\.displayName))")
        for peer in targets {
            browser.invitePeer(peer, to: session, withContext: nil, timeout: 15)
        }
    }

    @ObservationIgnored nonisolated(unsafe) private var nearbyPeers: Set<MCPeerID> = []
    nonisolated private let nearbyLock = NSLock()
    nonisolated private func nearbyPeersSnapshot() -> Set<MCPeerID> {
        nearbyLock.lock(); defer { nearbyLock.unlock() }
        return nearbyPeers
    }
    nonisolated private func updateNearby(_ peer: MCPeerID, found: Bool) {
        nearbyLock.lock(); defer { nearbyLock.unlock() }
        if found { nearbyPeers.insert(peer) } else { nearbyPeers.remove(peer) }
    }

    private var retryTask: Task<Void, Never>?
    private func scheduleRetry(after seconds: Double = 3) {
        retryTask?.cancel()
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self, !self.isConnected else { return }
            if self.isConnecting {
                self.scheduleRetry(after: 5)
                return
            }
            self.restartDiscovery()
            self.scheduleRetry(after: 15)
        }
    }

    func send(fileURL: URL, relationshipID: String, question: String? = nil) {
        let peers = session.connectedPeers
        guard !peers.isEmpty else {
            show("연결된 폰이 없어서 내 폰에만 저장했어요")
            return
        }
        var name = "\(relationshipID)__\(fileURL.lastPathComponent)"
        if let question, !question.isEmpty {
            name = "\(relationshipID)__\(Self.questionTag(question))__\(fileURL.lastPathComponent)"
        }
        isSending = true

        for peer in peers {
            session.sendResource(at: fileURL, withName: name, toPeer: peer) { [weak self] error in
                let message = error == nil ? "목소리를 보냈어요" : "보내기 실패: \(error!.localizedDescription)"
                Task { @MainActor in
                    self?.isSending = false
                    self?.show(message)
                }
            }
        }
    }

    @discardableResult
    func send(_ message: SyncMessage) -> Bool {
        let peers = session.connectedPeers
        guard !peers.isEmpty, let data = try? JSONEncoder().encode(message) else { return false }
        do {
            try session.send(data, toPeers: peers, with: .reliable)
            if message.kind != .exhibitActivity { print("[연동] 메시지 보냄: \(message.kind.rawValue) \(message.relationshipID)") }
            return true
        } catch {
            print("[연동] 메시지 보내기 실패: \(error)")
            return false
        }
    }

    func announce(_ message: String) {
        show(message)
    }

    private func show(_ message: String) {
        print("[연동] \(message)")
        lastEvent = message
        eventClearTask?.cancel()
        eventClearTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            self?.lastEvent = nil
        }
    }

    private func updatePeers() {
        connectedNames = session.connectedPeers.map { Self.shortName($0.displayName) }
    }

    private func handleReceived(file: URL, relationshipID: String, question: String?) {
        guard let actualID = onReceive?(relationshipID) else {
            show("받았지만 넣을 관계가 없어요")
            return
        }
        var finalFile = file
        if actualID != relationshipID {
            let renamed = file.deletingLastPathComponent()
                .appending(path: file.lastPathComponent.replacingOccurrences(of: "\(relationshipID)__", with: "\(actualID)__"))
            if (try? FileManager.default.moveItem(at: file, to: renamed)) != nil { finalFile = renamed }
        }
        VoiceStore.shared.addReceived(relationshipID: actualID, fileURL: finalFile, question: question)
        show("목소리가 도착했어요")
    }

    nonisolated private static func questionTag(_ question: String) -> String {
        let encoded = Data(question.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: ".")
            .replacingOccurrences(of: "=", with: "")
        return "q-" + encoded
    }

    nonisolated private static func question(fromTag tag: String) -> String? {
        guard tag.hasPrefix("q-") else { return nil }
        var base64 = String(tag.dropFirst(2))
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: ".", with: "/")
        while base64.count % 4 != 0 { base64 += "=" }
        guard let data = Data(base64Encoded: base64) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    nonisolated private static func shortName(_ displayName: String) -> String {
        guard let dash = displayName.lastIndex(of: "-") else { return displayName }
        return String(displayName[..<dash])
    }

    nonisolated static var receivedFolder: URL {
        URL.documentsDirectory.appending(path: "Recordings").appending(path: "Received")
    }
}

extension PeerLink: MCSessionDelegate {

    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        let name = peerID.displayName
        Task { @MainActor in
            self.updatePeers()
            switch state {
            case .connected:
                self.isConnecting = false
                self.retryTask?.cancel()
                self.show("\(Self.shortName(name))와 연결됐어요")
                self.onConnected?()
            case .notConnected:
                self.isConnecting = false
                print("[연동] 연결 끊김 / 초대 실패: \(name)")
                if !self.isConnected { self.scheduleRetry(after: 4) }
            case .connecting:
                self.isConnecting = true
                print("[연동] 연결 중: \(name)")
            @unknown default:   break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String,
                             fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        guard error == nil, let localURL else {
            let message = "받기 실패: \(error?.localizedDescription ?? "파일 없음")"
            Task { @MainActor in self.show(message) }
            return
        }

        let parts = resourceName.components(separatedBy: "__")
        let relationshipID = parts.count > 1 ? parts[0] : ""
        let question = parts.count > 2 ? Self.question(fromTag: parts[1]) : nil

        let folder = Self.receivedFolder
        let destination = folder.appending(path: resourceName)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: localURL, to: destination)
        } catch {
            let message = "받은 파일 저장 실패: \(error.localizedDescription)"
            Task { @MainActor in self.show(message) }
            return
        }

        Task { @MainActor in
            self.handleReceived(file: destination, relationshipID: relationshipID, question: question)
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            guard let message = try? JSONDecoder().decode(SyncMessage.self, from: data) else {
                print("[연동] 모르는 메시지라 무시했어요")
                return
            }
            print("[연동] 메시지 받음: \(message.kind.rawValue) \(message.relationshipID)")
            self.onMessage?(message)
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        print("[연동] 받는 중: \(resourceName)")
    }
}

extension PeerLink: MCNearbyServiceAdvertiserDelegate {

    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID,
                                withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        invitationHandler(true, session)
    }

    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("[연동] 알리기 실패: \(error) → Info.plist의 로컬 네트워크 설정을 확인해 주세요")
    }
}

extension PeerLink: MCNearbyServiceBrowserDelegate {

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        guard peerID != myPeerID else { return }
        updateNearby(peerID, found: true)
        guard !session.connectedPeers.contains(peerID),
              myPeerID.displayName < peerID.displayName
        else { return }
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 15)
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        updateNearby(peerID, found: false)
        print("[연동] 안 보임: \(peerID.displayName)")
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("[연동] 찾기 실패: \(error) → Info.plist의 로컬 네트워크 설정을 확인해 주세요")
    }
}

struct SyncMessage: Codable {
    enum Kind: String, Codable {
        case invite
        case accept
        case appearance
        case exhibitActivity
        case exhibitUnlock
        case exhibitReset
    }

    let kind: Kind
    let relationshipID: String
    var appearance: Appearance? = nil
    var updatedAt: Date? = nil
}
