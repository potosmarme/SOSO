import SwiftUI

struct HomeCarouselView: View {
    @Environment(AppFlow.self) private var flow

    var onRecordingChange: (Bool) -> Void = { _ in }

    var onOpenAlbum: () -> Void = {}

    var onOpenSettings: () -> Void = {}

    @State private var isMenuOpen = false

    private var relationships: [Relationship] { flow.relationships }

    @State private var selectedID: Relationship.ID?

    @State private var recorder = Recorder()
    @State private var isRetry = false
    @State private var previewPlayer = Player()
    @State private var showIsland = false
    @State private var isIslandOpen = false
    @State private var showFinishCard = false
    @State private var isIslandExpanded = false
    private static let islandBackdropWhite: Double = 0.45

    @State private var backdropID: Relationship.ID?

    @State private var stageFrame: CGRect = .zero

    @State private var playingRelationship: Relationship?
    @State private var sentRecording: PendingRecording?

    private static let addCardID = "__add_relationship__"

    private let groundLine: CGFloat = 0.71

    static let characterOffsetX: CGFloat = 0.06

    private let characterScale: CGFloat = 1.16

    private var isOnAddCard: Bool { selectedID == Self.addCardID }

    private var selected: Relationship {
        relationships.first(where: { $0.id == selectedID }) ?? relationships[0]
    }

    private var isRecording: Bool { recorder.status != .idle }

    private var guide: TutorialGuide { .shared }

    private var backdrop: BackgroundOption {
        let relationship = relationships.first(where: { $0.id == backdropID }) ?? selected
        return AppearanceCatalog.background(relationship.appearance.backgroundID)
    }

    private var ink: Color { backdrop.textColor }

    private var iconInk: Color { backdrop.isDark ? SosoColor.bgBase : SosoColor.homeIcon }

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let stageMidY = stageFrame.midY + insets.top
            let baseCharacterSize = max(100, min(stageFrame.height * 0.7, proxy.size.width * 0.48))
            let characterSize = baseCharacterSize * characterScale
            let stageBottomY = stageFrame.maxY + insets.top

            foreground
                .frame(width: proxy.size.width, height: proxy.size.height)
                .background {
                    GeometryReader { full in
                        ZStack {
                            pager(fullSize: full.size, stageMidY: stageMidY,
                                  stageBottomY: stageBottomY, characterSize: characterSize)

                            readabilityVeil
                                .allowsHitTesting(false)
                        }
                    }
                    .ignoresSafeArea()
                }
            .coordinateSpace(name: "home")
            .fullScreenCover(item: $sentRecording) { recording in
                SentSplashView(recording: recording) {
                    sentRecording = nil
                    guide.advance(from: .sending, to: .plus)
                }
            }
        }
        .animation(.spring(duration: 0.45, bounce: 0.2), value: recorder.status)
        .sensoryFeedback(.selection, trigger: selectedID)
        .sensoryFeedback(.impact, trigger: recorder.status)
        .onAppear {
            if selectedID == nil {
                let startID = flow.focusedRelationshipID ?? relationships[relationships.count / 2].id
                selectedID = startID
                backdropID = startID
                flow.focusedRelationshipID = startID
            }
        }
        .onChange(of: selectedID) { _, newID in
            isMenuOpen = false
            guard let newID, newID != Self.addCardID else { return }
            backdropID = newID
            flow.focusedRelationshipID = newID
        }
        .onChange(of: isRecording) { _, recording in
            if recording { isMenuOpen = false }
            onRecordingChange(recording)
        }
        .onChange(of: recorder.status) { _, status in
            if status == .recording { guide.advance(from: .recordStarting, to: .recording) }
            guard status == .finished else { return }
            if guide.step == .recording {
                guide.previewHeard = false
                guide.go(.preview)
            }
            previewPlayer.load(recorder.fileURL)
            showFinishCard = false
            showIsland = true
            isIslandOpen = true
            isIslandExpanded = true
        }
        .onChange(of: isIslandExpanded) { _, expanded in
            guard isIslandOpen, recorder.status == .finished else { return }
            showFinishCard = !expanded
            if !expanded, guide.previewHeard { guide.advance(from: .preview, to: .finishCard) }
        }
        .onChange(of: previewPlayer.currentTime) { _, time in
            guard guide.step == .preview, !guide.previewHeard else { return }
            let needed = min(2, max(0.3, previewPlayer.duration - 0.2))
            if time >= needed { guide.previewHeard = true }
        }
        .onChange(of: previewPlayer.hasFinishedOnce) { _, finished in
            if finished, guide.step == .preview { guide.previewHeard = true }
        }
        .overlay {
            if showFinishCard {
                RecordFinishCard(
                    message: "\(timeText(recorder.elapsed)) 동안 녹음했어요",
                    onRetake: retake,
                    onDone: finishAndSend
                )
                .transition(.opacity.combined(with: .scale(scale: 1.08)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: showFinishCard)
        .overlay {
            if showIsland && isIslandOpen && isIslandExpanded && guide.step != .preview {
                Color.white.opacity(max(Self.islandBackdropWhite, 0.001))
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { isIslandExpanded = false }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: isIslandExpanded)
        .overlay(alignment: .top) {
            if showIsland {
                PreviewIsland(
                    player: previewPlayer,
                    title: "\(selected.name)에게 보낼 목소리",
                    tint: selected.color,
                    earColor: selected.appearance.characterColor,
                    isOpen: isIslandOpen,
                    isExpanded: $isIslandExpanded
                ) {
                    if !isIslandOpen { showIsland = false }
                }
            }
        }
        .overlay {
            TutorialLayer(
                steps: [.record, .recordReady, .recordStarting, .recording, .preview, .finishCard, .sending,
                        .plus, .customizeMenu, .envelope, .album],
                onButton: { step in
                    if step == .recordReady {
                        isRetry = false
                        guide.go(.recordStarting)
                        Task { await recorder.start() }
                    }
                },
                onOutsideTap: { step in
                    if step == .preview, guide.previewHeard { isIslandExpanded = false }
                }
            )
        }
        .onChange(of: recorder.permissionDenied) { _, denied in
            if denied { guide.advance(from: .recordStarting, to: .recordReady) }
        }
        .alert("마이크 권한이 필요해요", isPresented: .constant(recorder.permissionDenied)) {
            Button("확인") {}
        } message: {
            Text("설정 > 소소에서 마이크를 허용해 주세요")
        }
        .fullScreenCover(item: $playingRelationship) { relationship in
            PlayerView(
                relationship: relationship,
                onClose: { didListen in
                    if didListen { flow.markListened(relationship.id) }
                    playingRelationship = nil
                },
                onAnswer: {
                    flow.markListened(relationship.id)
                    selectedID = relationship.id
                    playingRelationship = nil
                }
            )
        }
    }

    private func pager(fullSize: CGSize, stageMidY: CGFloat,
                       stageBottomY: CGFloat, characterSize: CGFloat) -> some View {
        let groundY = min(fullSize.height * groundLine, stageBottomY)
        let characterY = groundY - characterSize / 2

        return ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(relationships) { relationship in
                    RelationshipPage(
                        relationship: relationship,
                        size: fullSize,
                        characterCenterY: characterY,
                        characterSize: characterSize,
                        isRecording: isRecording && relationship.id == selectedID,
                        isTutorialTarget: relationship.id == selectedID,
                        onEnvelopeTap: {
                            guide.advance(from: .envelope, to: .listen)
                            playingRelationship = relationship
                        }
                    )
                }

                AddRelationshipPage(
                    background: backdrop,
                    size: fullSize,
                    centerY: stageMidY,
                    cardSize: CGSize(width: fullSize.width * 0.55,
                                     height: min(stageFrame.height * 0.85, fullSize.width * 0.55 * 1.3)),
                    action: { flow.openAddRelationship() }
                )
                .id(Self.addCardID)
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $selectedID)
        .scrollIndicators(.hidden)
        .scrollDisabled(isRecording)
        .frame(width: fullSize.width, height: fullSize.height)
        .ignoresSafeArea()
    }

    private var readabilityVeil: some View {
        let tint = backdrop.isDark ? Color.black : SosoColor.bgBase
        return VStack(spacing: 0) {
            LinearGradient(colors: [tint.opacity(0.55), tint.opacity(0)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 240)
            Spacer(minLength: 0)
            LinearGradient(colors: [tint.opacity(0), tint.opacity(0.6)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 320)
        }
        .animation(.easeInOut(duration: 0.45), value: backdrop.id)
    }

    private var foreground: some View {
        ZStack(alignment: .top) {
        if isMenuOpen {
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture { isMenuOpen = false }
        }

        VStack(spacing: 0) {
            HomeTopBar(
                title: "",
                isRecording: isRecording,
                ink: ink,
                onClose: {
                    recorder.discard()
                }
            )
            .zIndex(1)

            VStack(spacing: 17) {
                Text(isOnAddCard ? "새로운 관계" : selected.name)
                    .sosoText(.largeTitleBold)
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.opacity)

                ZStack {
                    Text(isOnAddCard ? "화면을 눌러\n새로운 관계를 추가해요" : selected.topic)
                        .sosoText(.bodyRegular)
                        .foregroundStyle(ink.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .opacity(isRecording ? 0 : 1)

                    recordingHeader
                        .opacity(isRecording ? 1 : 0)
                        .offset(y: isRecording ? 0 : 12)
                }
                .frame(height: 48)
            }
            .padding(.top, 61.5)
            .allowsHitTesting(false)

            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
                .onGeometryChange(for: CGRect.self) { geo in
                    geo.frame(in: .named("home"))
                } action: { frame in
                    stageFrame = frame
                }

            HStack(alignment: .bottom, spacing: 0) {
                albumButton
                    .frame(maxWidth: .infinity, alignment: .leading)

                RecordButton(isRecording: isRecording, color: selected.color) {
                    if isRecording {
                        recorder.stop()
                    } else if guide.step == .record {
                        guide.go(.recordReady)
                    } else {
                        isRetry = false
                        Task { await recorder.start() }
                    }
                }
                .tutorialTarget(.recordButton, cornerRadius: 47)
                .disabled(isOnAddCard)
                .opacity(isOnAddCard ? 0.3 : 1)

                plusMenuButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .zIndex(1)

            ZStack {
                pageDots
                    .opacity(isRecording ? 0 : 1)

                Text("\(timeText(recorder.elapsed)) / \(timeText(recorder.maxDuration))")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(ink)
                    .fixedSize()
                    .opacity(isRecording ? 1 : 0)
            }
            .frame(height: 8)
            .padding(.top, 24)
            .allowsHitTesting(false)
        }
        .padding(.horizontal, 16)
        }
    }

    static let sideButtonSize: CGFloat = 48
    static let plusButtonSize: CGFloat = 44
    static let plusIconSize: CGFloat = 26
    static let plusLineLength: CGFloat = 16.8
    static let plusLineThickness: CGFloat = 2.1
    static let albumIconSize = CGSize(width: 40, height: 42)
    static let albumIconInCircle = CGSize(width: 20, height: 21)
    static let menuItemWidth: CGFloat = 112

    private var albumButton: some View {
        Button {
            isMenuOpen = false
            guide.advance(from: .album, to: .albumPick)
            onOpenAlbum()
        } label: {
            Image("home_album")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(iconInk)
                .frame(width: Self.albumIconInCircle.width, height: Self.albumIconInCircle.height)
                .frame(width: Self.plusButtonSize, height: Self.plusButtonSize)
                .sosoGlassCircle()
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .tutorialTarget(.albumButton, cornerRadius: Self.plusButtonSize / 2)
        .opacity(isRecording ? 0 : 1)
        .allowsHitTesting(!isRecording)
        .accessibilityLabel("앨범")
    }

    private var plusMenuButton: some View {
        Button {
            isMenuOpen.toggle()
            guide.advance(from: .plus, to: .customizeMenu)
        } label: {
            PlusMark(length: Self.plusLineLength, thickness: Self.plusLineThickness)
                .fill(iconInk)
                .frame(width: Self.plusIconSize, height: Self.plusIconSize)
                .rotationEffect(.degrees(isMenuOpen ? 45 : 0))
                .frame(width: Self.plusButtonSize, height: Self.plusButtonSize)
                .sosoGlassCircle()
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .tutorialTarget(.plusButton, cornerRadius: Self.plusButtonSize / 2)
        .accessibilityLabel(isMenuOpen ? "메뉴 닫기" : "메뉴 열기")
        .overlay(alignment: .bottomTrailing) {
            if isMenuOpen {
                VStack(alignment: .trailing, spacing: 8) {
                    menuItem(title: "설정", icon: "gearshape", order: 1) {
                        onOpenSettings()
                    }
                    menuItem(title: "꾸미기", icon: "face.smiling", order: 0) {
                        guide.advance(from: .customizeMenu, to: .customize)
                        if let id = flow.focusedRelationshipID ?? relationships.first?.id {
                            flow.openCustomize(for: id)
                        }
                    }
                }
                .padding(.bottom, Self.plusButtonSize + 10)
                .fixedSize()
            }
        }
        .opacity(isRecording ? 0 : 1)
        .allowsHitTesting(!isRecording)
        .animation(.spring(duration: 0.35, bounce: 0.25), value: isMenuOpen)
        .sensoryFeedback(.selection, trigger: isMenuOpen)
    }

    private func menuItem(title: String, icon: String, order: Int,
                          action: @escaping () -> Void) -> some View {
        Button {
            isMenuOpen = false
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(SosoColor.inkMain)
            .padding(.horizontal, 16)
            .frame(width: Self.menuItemWidth, height: 44)
            .background(Capsule().fill(SosoColor.bgBase.opacity(0.95)))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .tutorialTarget(.customizeMenu, cornerRadius: 22, enabled: title == "꾸미기")
        .transition(
            AnyTransition.opacity
                .combined(with: .offset(y: 16))
                .combined(with: .scale(scale: 0.9, anchor: .bottomTrailing))
                .animation(.spring(duration: 0.35, bounce: 0.25).delay(Double(order) * 0.05))
        )
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(relationships) { relationship in
                Circle()
                    .fill(SosoColor.dotGray.opacity(!isOnAddCard && relationship.id == selected.id ? 1.0 : 0.3))
                    .frame(width: 8, height: 8)
            }
            Image(systemName: "plus")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(SosoColor.dotGray.opacity(isOnAddCard ? 1.0 : 0.3))
        }
    }

    private var recordingHeader: some View {
        VStack(alignment: .center, spacing: 4) {
            Text("녹음 중")
                .font(.caption.weight(.semibold))
                .foregroundStyle(ink.opacity(0.7))
            Text("질문에 대한 대답을 녹음해요.")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ink)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var hintText: String {
        if isRecording { return "한 번 더 누르면 녹음이 끝나요" }
        if isRetry { return "다시 말해보세요!" }
        return "듣고 나서, 눌러서 답을 녹음해요"
    }

    private func closeFinishUI() {
        previewPlayer.stop()
        showFinishCard = false
        isIslandOpen = false
        isIslandExpanded = false
    }

    private func retake() {
        closeFinishUI()
        guide.advance(from: .finishCard, to: .recordStarting)
        Task { await recorder.restart() }
    }

    private func finishAndSend() {
        closeFinishUI()
        guide.advance(from: .finishCard, to: .sending)
        let pending = PendingRecording(
            relationship: selected,
            fileURL: recorder.fileURL,
            duration: recorder.elapsed
        )
        recorder.reset()
        if let url = pending.fileURL {
            let question = pending.relationship.topic
            let savedURL = VoiceStore.shared.addSent(relationshipID: pending.relationship.id, fileURL: url,
                                                     duration: pending.duration, question: question)
            if !pending.relationship.isPractice {
                PeerLink.shared.send(fileURL: savedURL, relationshipID: pending.relationship.id, question: question)
            }
            QuestionBank.shared.advance(for: pending.relationship.id)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            sentRecording = pending
        }
    }

    private func timeText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

private struct RelationshipPage: View {
    let relationship: Relationship
    let size: CGSize
    let characterCenterY: CGFloat
    let characterSize: CGFloat
    let isRecording: Bool
    var isTutorialTarget = false
    let onEnvelopeTap: () -> Void

    private var background: BackgroundOption {
        AppearanceCatalog.background(relationship.appearance.backgroundID)
    }

    private var character: CharacterOption {
        AppearanceCatalog.character(relationship.appearance.characterID)
    }

    private enum SosoLayout {
        static let x: CGFloat = 77
        static let y: CGFloat = 335
        static let height: CGFloat = 299
        static let envelope = CGPoint(x: 77 + 236, y: 335 - 15)
    }

    private var envelopePosition: CGPoint {
        if character.usesParts { return SosoLayout.envelope }
        return CGPoint(x: characterX + characterSize * 0.45,
                       y: characterCenterY - characterSize * 0.45)
    }

    private var characterX: CGFloat {
        size.width / 2 + size.width * HomeCarouselView.characterOffsetX
    }

    var body: some View {
        ZStack {
            CardBackground(background: background,
                           fallbackColor: relationship.color,
                           blurRadius: CardBackground.stageBlur(for: size.width))
                .scaleEffect(isRecording ? 1.04 : 1)
                .frame(width: size.width, height: size.height)
                .clipped()

            if character.usesParts {
                SosoCharacter(color: relationship.appearance.characterColor)
                    .frame(width: SosoLayout.height * SosoCharacter.canvasRatio, height: SosoLayout.height)
                    .position(x: SosoLayout.x + SosoLayout.height * SosoCharacter.canvasRatio / 2,
                              y: SosoLayout.y + SosoLayout.height / 2)
            } else {
                CharacterView(character: character, size: characterSize,
                              showsShadow: true, appearance: relationship.appearance)
                    .position(x: characterX, y: characterCenterY)
            }

            if relationship.hasNewMessage {
                Button(action: onEnvelopeTap) {
                    EnvelopeBadge(color: relationship.color)
                }
                .buttonStyle(.plain)
                .tutorialTarget(.envelope, cornerRadius: 22, enabled: isTutorialTarget)
                .position(envelopePosition)
                .opacity(isRecording ? 0 : 1)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .animation(.easeOut(duration: 0.5), value: isRecording)
    }
}

private struct AddRelationshipPage: View {
    let background: BackgroundOption
    let size: CGSize
    let centerY: CGFloat
    let cardSize: CGSize
    let action: () -> Void

    var body: some View {
        ZStack {
            CardBackground(background: background, fallbackColor: .gray, blurRadius: 24)
                .frame(width: size.width, height: size.height)
                .clipped()

            (background.isDark ? Color.black.opacity(0.2) : Color.white.opacity(0.25))

            AddRelationshipCard(ink: background.textColor, action: action)
                .frame(width: cardSize.width, height: max(1, cardSize.height))
                .position(x: size.width / 2, y: centerY)
        }
        .frame(width: size.width, height: size.height)
    }
}

private struct EnvelopeBadge: View {
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)

            Image(systemName: "envelope.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)
        }
    }
}

#Preview {
    HomeCarouselView()
        .environment(AppFlow())
}

private extension View {
    @ViewBuilder
    func sosoGlassCircle() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(.white.opacity(0.25)).interactive(), in: .circle)
                .environment(\.colorScheme, .light)
        } else {
            self.background {
                ZStack {
                    Circle().fill(.ultraThinMaterial)
                    Circle().fill(Color.white.opacity(0.25))
                }
                .environment(\.colorScheme, .light)
            }
        }
    }
}

private struct PlusMark: Shape {
    let length: CGFloat
    let thickness: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = thickness / 2
        path.addRoundedRect(in: CGRect(x: c.x - length / 2, y: c.y - r, width: length, height: thickness),
                            cornerSize: CGSize(width: r, height: r))
        path.addRoundedRect(in: CGRect(x: c.x - r, y: c.y - length / 2, width: thickness, height: length),
                            cornerSize: CGSize(width: r, height: r))
        return path
    }
}
