import SwiftUI

struct PlayerView: View {
    let relationship: Relationship
    var onClose: (_ didListen: Bool) -> Void = { _ in }
    var onAnswer: () -> Void = {}

    @State private var player = Player()
    @State private var record: VoiceRecord?
    @State private var isTagging = false

    private var guide: TutorialGuide { .shared }

    private static let backdropDim: Double = 0.35
    private static let cardLift: CGFloat = -4
    private static let questionToBar: CGFloat = 50

    var body: some View {
        GeometryReader { proxy in
        let cardHeight = max(200, min(CustomizeView.cardSize.height, proxy.size.height - 430))
        let cardWidth = cardHeight * CustomizeView.cardSize.width / CustomizeView.cardSize.height
        ZStack {
            BlurredBackdrop(background: AppearanceCatalog.background(relationship.appearance.backgroundID))
            Color.black.opacity(Self.backdropDim)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 20) {
                HStack {
                    Button("닫기") {
                        player.stop()
                        if player.hasFinishedOnce, let record { VoiceStore.shared.markHeard(record.id) }
                        onClose(player.hasFinishedOnce)
                    }
                    .foregroundStyle(.white)
                    .opacity(guide.isActive ? 0 : 1)
                    .disabled(guide.isActive)
                    Spacer()
                }
                .frame(height: 44)

                Spacer()

                VStack(spacing: 16) {
                    RelationshipCard(relationship: cardWithoutBadge)
                        .frame(width: cardWidth, height: cardHeight)

                    Text("\(relationship.name)\(subjectParticle(relationship.name)) 보낸 목소리")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)

                    Text(record?.question ?? relationship.topic)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .offset(y: Self.cardLift)

                VStack(spacing: 8) {
                    ProgressView(value: player.progress)
                        .tint(relationship.color)
                    HStack {
                        Text(timeText(player.currentTime))
                        Spacer()
                        Text(timeText(player.duration))
                    }
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.6))
                }
                .opacity(player.status == .empty ? 0.3 : 1)
                .padding(.top, Self.questionToBar - 20 + Self.cardLift)

                Button {
                    Task { await player.togglePlay() }
                } label: {
                    Image(systemName: player.status == .playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(width: 72, height: 72)
                        .background(Circle().fill(Color.white))
                }
                .buttonStyle(.plain)
                .disabled(player.status == .empty)
                .opacity(player.status == .empty ? 0.3 : 1)

                if player.status == .empty {
                    Text("아직 받은 목소리가 없어요\n(테스트: 녹음을 하나 해 두면 그 파일이 재생돼요)")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }

                SosoCTAButton(title: "다음") {
                    player.stop()
                    guide.advance(from: .listen, to: .tagMain)
                    withAnimation(.easeInOut(duration: 0.3)) { isTagging = true }
                }
                .padding(.horizontal, SosoCTAButton.sideInset - 20)
            }
            .padding(.horizontal, 20)

            if isTagging {
                HashtagView(
                    relationship: relationship,
                    onBack: {
                        if guide.step == .tagMain || guide.step == .tagCustom || guide.step == .tagging { guide.go(.listen) }
                        withAnimation(.easeInOut(duration: 0.3)) { isTagging = false }
                    },
                    onConfirm: { mainTag, customTags in
                        if let record {
                            VoiceStore.shared.setTags(record.id, main: mainTag, custom: customTags)
                        } else {
                            print("[태그] 기록 없는 샘플 음성이라 저장 안 함: \(mainTag.label) / \(customTags)")
                        }
                        guide.tagged(main: mainTag, custom: customTags)
                        onAnswer()
                    }
                )
                .transition(.move(edge: .trailing))
            }
        }
        }
        .onAppear {
            record = VoiceStore.shared.nextToListen(for: relationship.id)
            if let record, let url = VoiceStore.shared.fileURL(of: record),
               FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
                player.load(url)
            } else {
                record = nil
                player.load(SampleVoice.url(for: relationship))
            }
        }
        .onDisappear {
            player.stop()
        }
    }

    private var cardWithoutBadge: Relationship {
        var copy = relationship
        copy.hasNewMessage = false
        return copy
    }

    private func subjectParticle(_ word: String) -> String {
        guard let last = word.unicodeScalars.last,
              (0xAC00...0xD7A3).contains(last.value) else { return "가" }
        return (last.value - 0xAC00) % 28 == 0 ? "가" : "이"
    }

    private func timeText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

#Preview {
    PlayerView(relationship: Relationship.samples[0])
}
