import SwiftUI
import Observation

@Observable
final class AppFlow {

    enum Screen: Equatable {
        case splash
        case addRelationship
        case setupCharacter
        case setupIntro
        case setupBackground
        case tutorial
        case customize(String)
        case home
        case exhibitOnboarding
        case exhibitLock
    }

    var screen: Screen = .splash

    static let usesCharacterStep = true

    struct SetupDraft: Equatable {
        var name: String
        var tag: RelationshipTag
        var appearance: Appearance = .default
    }

    var setupDraft: SetupDraft?

    private(set) var hasCompletedOnboarding: Bool

    var isOnboarding: Bool { !hasCompletedOnboarding }

    private(set) var relationships: [Relationship]

    var focusedRelationshipID: String?

    private(set) var incomingInvite: SyncMessage?
    private(set) var acceptingInvite: SyncMessage?

    @ObservationIgnored private var invitesToResend: Set<String> = []

    var canShowInvite: Bool {
        guard incomingInvite != nil, acceptingInvite == nil else { return false }
        switch screen {
        case .home, .splash:
            return true
        case .exhibitLock:
            return ExhibitMode.shared.isUnlocked
        case .addRelationship:
            return setupDraft == nil
        default:
            return false
        }
    }

    private static let relationshipsKey = "soso.relationships"
    private static let onboardingKey = "soso.onboardingDone"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.relationshipsKey),
           let saved = try? JSONDecoder().decode([Relationship].self, from: data) {
            relationships = saved
        } else {
            relationships = Relationship.samples
        }
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Self.onboardingKey)
    }

    func relationship(_ id: String) -> Relationship? {
        relationships.first(where: { $0.id == id })
    }

    func finishSplash() {
        screen = hasCompletedOnboarding ? .home : firstRunScreen
    }

    private var firstRunScreen: Screen {
        guard ExhibitMode.shared.showsLockScreen else { return .addRelationship }
        TutorialGuide.shared.skip()
        return .exhibitLock
    }

    func openAddRelationship() {
        setupDraft = nil
        screen = .addRelationship
    }

    func beginSetup(name: String, tag: RelationshipTag, colorID: String? = nil) {
        var appearance = setupDraft?.appearance ?? .default
        if setupDraft == nil || setupDraft?.tag != tag, let colorID {
            appearance.colorID = colorID
        }
        setupDraft = SetupDraft(name: name, tag: tag, appearance: appearance)
        screen = .setupIntro
    }

    func cancelAddRelationship() {
        setupDraft = nil
        screen = .home
    }

    func chooseCharacter(_ characterID: String) {
        setupDraft?.appearance.characterID = characterID
        screen = .setupIntro
    }

    func continueFromIntro() {
        screen = Self.usesCharacterStep ? .setupCharacter : .setupBackground
    }

    func backFromIntro() {
        screen = .addRelationship
    }

    func chooseColor(_ colorID: String) {
        setupDraft?.appearance.colorID = colorID
        screen = .setupBackground
    }

    func backFromColor(keeping colorID: String) {
        setupDraft?.appearance.colorID = colorID
        screen = .setupIntro
    }

    func backToAddRelationship(keeping characterID: String) {
        setupDraft?.appearance.characterID = characterID
        screen = .addRelationship
    }

    func backFromBackground(keeping backgroundID: String) {
        setupDraft?.appearance.backgroundID = backgroundID
        screen = Self.usesCharacterStep ? .setupCharacter : .setupIntro
    }

    func finishSetup(backgroundID: String) {
        guard var draft = setupDraft else {
            screen = .home
            return
        }
        draft.appearance.backgroundID = backgroundID

        let isPractice = ExhibitMode.shared.isMakingPracticeRelationship
        let new = Relationship(
            id: UUID().uuidString,
            name: draft.name,
            tag: draft.tag,
            appearance: draft.appearance,
            appearanceUpdatedAt: .now,
            isPractice: isPractice
        )
        relationships.append(new)
        save()

        if isPractice {
        } else if markInvite(new.id), PeerLink.shared.send(inviteMessage(for: new)) {
            PeerLink.shared.announce("상대 폰에 초대를 보냈어요")
        } else {
            PeerLink.shared.announce("연결되면 초대를 보낼게요")
        }

        focusedRelationshipID = new.id
        setupDraft = nil
        if !hasCompletedOnboarding {
            completeOnboarding()
            TutorialGuide.shared.arrivedHome(relationshipID: new.id)
        }
        screen = .home
    }

    func finishTutorial() {
        completeOnboarding()
        screen = .home
    }

    private func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: Self.onboardingKey)
    }

    func showExhibitOnboarding() {
        setupDraft = nil
        screen = .exhibitOnboarding
        ExhibitMode.shared.unlockPeer()
    }

    func finishExhibitOnboarding() {
        guard screen == .exhibitOnboarding else { return }
        openAddRelationship()
    }

    func openCustomize(for id: String) {
        screen = .customize(id)
    }

    func confirm(_ newValue: Appearance, for id: String) {
        guard let index = relationships.firstIndex(where: { $0.id == id }) else { return }
        relationships[index].appearance = newValue
        relationships[index].appearanceUpdatedAt = .now
        save()
        PeerLink.shared.send(appearanceMessage(for: relationships[index]))
        focusedRelationshipID = id
        screen = .home
        TutorialGuide.shared.finishCustomize(flow: self)
    }

    func cancelCustomize() {
        screen = .home
        TutorialGuide.shared.finishCustomize(flow: self)
    }

    func markListened(_ id: String) {
        guard let index = relationships.firstIndex(where: { $0.id == id }) else { return }
        relationships[index].hasNewMessage = VoiceStore.shared.hasUnheard(for: id)
        save()
    }

    func receiveVoice(relationshipID: String) -> String? {
        let index = relationships.firstIndex(where: { $0.id == relationshipID })
            ?? relationships.firstIndex(where: { $0.id == focusedRelationshipID })
            ?? relationships.indices.first
        guard let index else { return nil }
        relationships[index].hasNewMessage = true
        save()
        return relationships[index].id
    }

    func startAcceptingInvite() {
        guard let invite = incomingInvite else { return }
        acceptingInvite = invite
        incomingInvite = nil
        setupDraft = nil
        screen = .addRelationship
        TutorialGuide.shared.advance(from: .start, to: .setup)
    }

    func dismissInvite() {
        incomingInvite = nil
    }

    func cancelAcceptingInvite() {
        acceptingInvite = nil
        screen = hasCompletedOnboarding ? .home : firstRunScreen
    }

    func acceptInvite(name: String, tag: RelationshipTag) {
        guard let invite = acceptingInvite else { return }
        acceptingInvite = nil

        if let index = relationships.firstIndex(where: { $0.id == invite.relationshipID }) {
            relationships[index].name = name
            relationships[index].tag = tag
            relationships[index].isLinked = true
            applyIfNewer(invite, at: index)
        } else {
            relationships.append(Relationship(
                id: invite.relationshipID,
                name: name,
                tag: tag,
                appearance: invite.appearance ?? .default,
                isLinked: true,
                appearanceUpdatedAt: invite.updatedAt ?? .now
            ))
        }
        save()
        PeerLink.shared.send(SyncMessage(kind: .accept, relationshipID: invite.relationshipID))

        focusedRelationshipID = invite.relationshipID
        if !hasCompletedOnboarding {
            completeOnboarding()
            TutorialGuide.shared.arrivedHome(relationshipID: invite.relationshipID)
        }
        screen = .home
    }

    func handle(_ message: SyncMessage) {
        let index = relationships.firstIndex(where: { $0.id == message.relationshipID })

        switch message.kind {
        case .invite:
            if let index {
                relationships[index].isLinked = true
                applyIfNewer(message, at: index)
                save()
                PeerLink.shared.send(SyncMessage(kind: .accept, relationshipID: message.relationshipID))
            } else if acceptingInvite?.relationshipID != message.relationshipID {
                incomingInvite = message
            }

        case .accept:
            guard let index else { return }
            invitesToResend.remove(message.relationshipID)
            if !relationships[index].isLinked {
                relationships[index].isLinked = true
                save()
                PeerLink.shared.announce("\(relationships[index].name)와 소곤이가 이어졌어요")
            }

        case .appearance:
            guard let index else { return }
            if applyIfNewer(message, at: index) {
                save()
                PeerLink.shared.announce("\(relationships[index].name)의 소곤이가 새로 꾸며졌어요")
            }

        case .exhibitActivity, .exhibitUnlock, .exhibitReset:
            break
        }
    }

    func syncAll() {
        for relationship in relationships where !relationship.isPractice {
            if relationship.isLinked {
                PeerLink.shared.send(appearanceMessage(for: relationship))
            } else if invitesToResend.contains(relationship.id) {
                PeerLink.shared.send(inviteMessage(for: relationship))
            }
        }
    }

    @discardableResult
    private func applyIfNewer(_ message: SyncMessage, at index: Int) -> Bool {
        guard let appearance = message.appearance,
              let updatedAt = message.updatedAt,
              updatedAt > relationships[index].appearanceUpdatedAt
        else { return false }
        let changed = relationships[index].appearance != appearance
        relationships[index].appearance = appearance
        relationships[index].appearanceUpdatedAt = updatedAt
        return changed
    }

    private func markInvite(_ id: String) -> Bool {
        invitesToResend.insert(id)
        return true
    }

    private func inviteMessage(for relationship: Relationship) -> SyncMessage {
        SyncMessage(kind: .invite, relationshipID: relationship.id,
                    appearance: relationship.appearance, updatedAt: relationship.appearanceUpdatedAt)
    }

    private func appearanceMessage(for relationship: Relationship) -> SyncMessage {
        SyncMessage(kind: .appearance, relationshipID: relationship.id,
                    appearance: relationship.appearance, updatedAt: relationship.appearanceUpdatedAt)
    }

    func resetAll() {
        UserDefaults.standard.removeObject(forKey: Self.relationshipsKey)
        UserDefaults.standard.removeObject(forKey: Self.onboardingKey)
        VoiceStore.shared.removeAll()
        QuestionBank.shared.reset()
        relationships = Relationship.samples
        hasCompletedOnboarding = false
        setupDraft = nil
        focusedRelationshipID = nil
        incomingInvite = nil
        acceptingInvite = nil
        invitesToResend = []
        TutorialGuide.shared.reset()
        screen = .splash
    }

    private func save() {
        if let data = try? JSONEncoder().encode(relationships) {
            UserDefaults.standard.set(data, forKey: Self.relationshipsKey)
        }
    }
}
