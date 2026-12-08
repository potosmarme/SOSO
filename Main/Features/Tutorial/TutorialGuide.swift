import SwiftUI
import Observation

enum TutorialTarget: Hashable {
    case recordButton, island, finishCard, plusButton, customizeMenu, envelope
    case tagChips, tagInput
    case albumButton, albumTile, folderCard, recordRow, monthDial
}

struct TutorialTargetFrame: Equatable {
    var rect: CGRect
    var cornerRadius: CGFloat
}

@Observable
final class TutorialGuide {
    static let shared = TutorialGuide()

    enum Step: Int, CaseIterable {
        case start
        case setup
        case record
        case recordReady
        case recordStarting
        case recording
        case preview
        case finishCard
        case sending
        case plus
        case customizeMenu
        case customize
        case envelope
        case listen
        case tagMain
        case tagCustom
        case tagging
        case album
        case albumPick
        case folder
        case playRecord
        case folderBack
        case dial
    }

    private(set) var step: Step?

    var frames: [TutorialTarget: TutorialTargetFrame] = [:]

    private(set) var relationshipID: String?
    private(set) var recordID: String?
    private(set) var folder: AlbumFolder?
    var previewHeard = false

    private init() {
        let onboardingDone = UserDefaults.standard.bool(forKey: "soso.onboardingDone")
        step = (onboardingDone || !ExhibitMode.shared.isOn) ? nil : .start
    }

    var isActive: Bool { step != nil }

    var locksIsland: Bool { step == .preview && !previewHeard }

    func go(_ next: Step) {
        withAnimation(.easeInOut(duration: 0.25)) { step = next }
    }

    func advance(from: Step, to: Step) {
        if step == from { go(to) }
    }

    func begin() { go(.setup) }

    func skip() {
        clear()
        withAnimation(.easeInOut(duration: 0.25)) { step = nil }
    }

    func arrivedHome(relationshipID: String) {
        guard step == .start || step == .setup else { return }
        clear()
        self.relationshipID = relationshipID
        go(.record)
    }

    func restart(relationshipID: String) {
        clear()
        self.relationshipID = relationshipID
        go(.record)
    }

    func reset() {
        clear()
        step = ExhibitMode.shared.isOn ? .start : nil
    }

    func finish() {
        withAnimation(.easeInOut(duration: 0.25)) { step = nil }
    }

    private func clear() {
        relationshipID = nil
        recordID = nil
        folder = nil
        previewHeard = false
    }

    func finishCustomize(flow: AppFlow) {
        guard step == .customize, let id = relationshipID ?? flow.focusedRelationshipID else { return }
        relationshipID = id
        recordID = VoiceStore.shared.addTutorialVoice(relationshipID: id,
                                                      question: flow.relationship(id)?.topic)
        _ = flow.receiveVoice(relationshipID: id)
        go(.envelope)
    }

    func tagged(main: EmotionTag, custom: [String]) {
        guard step == .tagging else { return }
        folder = custom.isEmpty ? .main(main) : .custom
        go(.album)
    }
}

struct TutorialScene {
    var target: TutorialTarget? = nil
    var caption: String? = nil
    var title: String? = nil
    var body: String? = nil
    var button: String? = nil
    var secondary: String? = nil
    var dim: Double = TutorialScript.dim
    var holeScale: CGFloat = 1
    var holePadding: CGFloat = 6
    var darkCaption = false
    var captionSide: CaptionSide = .auto

    enum CaptionSide { case auto, above, below }
}

enum TutorialScript {
    static let dim: Double = 0.85

    static let settleDelay: Double = 0.5

    static func delay(for step: TutorialGuide.Step) -> Double {
        switch step {
        case .start, .recordReady, .recordStarting, .finishCard, .sending, .tagCustom:
            return 0
        case .recording:
            return 0.5
        case .preview:
            return 0.3
        case .customizeMenu:
            return 0.35
        default:
            return settleDelay
        }
    }

    static func scene(for step: TutorialGuide.Step, guide: TutorialGuide) -> TutorialScene {
        switch step {
        case .start:
            return TutorialScene(title: "소소를 같이 둘러볼까요?",
                                 body: "직접 목소리를 남겨 보면서\n하나씩 알려 드릴게요.",
                                 button: "시작하기",
                                 secondary: "튜토리얼 없이 간단하게 둘러볼게요!")
        case .setup:
            return TutorialScene(dim: 0)
        case .record:
            return TutorialScene(target: .recordButton,
                                 caption: "버튼을 눌러\n오늘의 질문에 목소리로 답해 보세요.",
                                 holePadding: 4)
        case .recordReady:
            return TutorialScene(title: "녹음을 시작해봐요!",
                                 body: "질문을 보고 떠오르는 말을\n편하게 남겨 주세요.",
                                 button: "시작")
        case .recording:
            return TutorialScene(target: .recordButton,
                                 caption: "다 말했다면\n한 번 더 눌러 녹음을 끝내요.",
                                 holeScale: 1.5, holePadding: 4)
        case .preview:
            return TutorialScene(target: .island,
                                 caption: guide.previewHeard
                                    ? "다 들었다면 화면 아무 곳이나 눌러 주세요."
                                    : "보내기 전에 방금 남긴 목소리를\n먼저 들어볼 수 있어요.",
                                 holePadding: 2)
        case .finishCard:
            return TutorialScene(target: .finishCard,
                                 caption: "완료를 누르면 목소리가 전해져요.\n다시 녹음해도 괜찮아요.",
                                 holePadding: 0)
        case .plus:
            return TutorialScene(target: .plusButton,
                                 caption: "+ 버튼을 눌러 보세요.",
                                 holePadding: 4)
        case .customizeMenu:
            return TutorialScene(target: .customizeMenu,
                                 caption: "소곤이를 함께 꾸밀 수 있어요.",
                                 holePadding: 4)
        case .recordStarting, .sending, .customize, .listen, .tagging:
            return TutorialScene(dim: 0)
        case .envelope:
            return TutorialScene(target: .envelope,
                                 caption: "목소리가 도착했어요!\n봉투를 눌러 들어 봐요.",
                                 holePadding: 4)
        case .tagMain:
            return TutorialScene(target: .tagChips,
                                 caption: "태그 중 마음에 드는 태그를 골라주세요.\n나중에 앨범에서 모아 들을 수 있어요.",
                                 holePadding: 16, captionSide: .below)
        case .tagCustom:
            return TutorialScene(target: .tagInput,
                                 caption: "여기서 나만의 태그를 추가할 수 있어요.",
                                 holePadding: 14, captionSide: .below)
        case .album:
            return TutorialScene(target: .albumButton,
                                 caption: "주고받은 목소리는\n앨범에 차곡차곡 모여요.",
                                 holePadding: 6)
        case .albumPick:
            return TutorialScene(target: .albumTile,
                                 caption: "목소리를 꺼내 볼 사람을 골라요.",
                                 holePadding: 2)
        case .folder:
            return TutorialScene(target: .folderCard,
                                 caption: "방금 단 태그 폴더에\n목소리가 들어갔어요.",
                                 holePadding: 2)
        case .playRecord:
            return TutorialScene(target: .recordRow,
                                 caption: "눌러서 다시 들어 봐요.",
                                 holePadding: 4)
        case .folderBack:
            return TutorialScene(title: "듣고 싶은 날엔 언제든\n여기서 다시 꺼내 들어요",
                                 button: "돌아가기")
        case .dial:
            return TutorialScene(target: .monthDial,
                                 caption: "위로 밀어 올리면\n캘린더를 볼 수 있어요.",
                                 holePadding: 20)
        }
    }
}
