import SwiftUI
import UIKit

struct PreviewIsland: View {
    let player: Player
    let title: String
    let tint: Color
    let earColor: Color
    let isOpen: Bool
    @Binding var isExpanded: Bool
    let onClosed: () -> Void

    private enum Phase { case island, compact, expanded }
    @State private var phase: Phase = .island

    private enum Size {
        static let island = CGSize(width: 126, height: 37)
        static let islandTop: CGFloat = 11
        static let noIslandTop: CGFloat = 8
        static let compactWidth: CGFloat = 250
        static let expandedWidth: CGFloat = 361
        static let expandedHeight: CGFloat = 159
        static let minSideMargin: CGFloat = 11
        static let expandedRadius: CGFloat = 44
        static let contentTopWithIsland: CGFloat = 42
        static let contentTopNoIsland: CGFloat = 18
        static let contentSide: CGFloat = 32
        static let avatar: CGFloat = 44
        static let face = CGSize(width: 36, height: 27)
        static let avatarToText: CGFloat = 14
        static let titleToPlayer: CGFloat = 12
        static let spring = Animation.spring(duration: 0.5, bounce: 0.28)
    }

    private static var hasIsland: Bool {
        let top = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.safeAreaInsets.top ?? 0
        return top >= 55
    }

    private var topPadding: CGFloat { Self.hasIsland ? Size.islandTop : Size.noIslandTop }
    private var contentTop: CGFloat { Self.hasIsland ? Size.contentTopWithIsland : Size.contentTopNoIsland }

    private func shapeSize(screenWidth: CGFloat) -> CGSize {
        switch phase {
        case .island:   return Size.island
        case .compact:  return CGSize(width: Size.compactWidth, height: Size.island.height)
        case .expanded: return CGSize(width: expandedWidth(screenWidth: screenWidth),
                                      height: expandedHeight)
        }
    }

    private func expandedWidth(screenWidth: CGFloat) -> CGFloat {
        min(Size.expandedWidth, screenWidth - Size.minSideMargin * 2)
    }

    private var expandedHeight: CGFloat {
        Size.expandedHeight - (Size.contentTopWithIsland - contentTop)
    }

    private var cornerRadius: CGFloat {
        phase == .expanded ? Size.expandedRadius : Size.island.height / 2
    }

    var body: some View {
        GeometryReader { proxy in
            let size = shapeSize(screenWidth: proxy.size.width)
            let expandedWidth = expandedWidth(screenWidth: proxy.size.width)

            ZStack(alignment: .top) {
                compactContent
                    .frame(width: Size.compactWidth, height: Size.island.height)
                    .opacity(phase == .compact ? 1 : 0)

                expandedContent
                    .frame(width: expandedWidth, height: expandedHeight, alignment: .top)
                    .opacity(phase == .expanded ? 1 : 0)
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .background(.black, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(phase == .expanded ? 0.25 : 0), radius: 16, y: 6)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .tutorialTarget(.island, cornerRadius: cornerRadius)
            .onTapGesture {
                if TutorialGuide.shared.locksIsland { return }
                isExpanded.toggle()
            }
            .opacity(!Self.hasIsland && phase == .island ? 0 : 1)
            .frame(maxWidth: .infinity)
            .padding(.top, topPadding)
        }
        .ignoresSafeArea()
        .sensoryFeedback(.impact(weight: .light), trigger: phase)
        .onAppear {
            if isOpen {
                isExpanded = true
                withAnimation(Size.spring) { phase = .expanded }
            }
        }
        .onChange(of: isOpen) { _, open in
            if open {
                isExpanded = true
                withAnimation(Size.spring) { phase = .expanded }
            } else {
                close()
            }
        }
        .onChange(of: isExpanded) { _, expanded in
            guard isOpen else { return }
            withAnimation(Size.spring) { phase = expanded ? .expanded : .compact }
        }
        .onChange(of: player.status) { old, new in
            if old == .playing, new == .ready, player.hasFinishedOnce, isOpen {
                isExpanded = false
            }
        }
    }

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: Size.titleToPlayer) {
            HStack(spacing: Size.avatarToText) {
                Circle()
                    .fill(.white)
                    .frame(width: Size.avatar, height: Size.avatar)
                    .overlay {
                        SosoHead(earColor: earColor)
                            .frame(width: Size.face.width, height: Size.face.height)
                    }

                VStack(alignment: .leading, spacing: 0) {
                    Text("보내기 전에 확인해봐요")
                        .font(.system(size: 12))
                        .tracking(-0.43)
                        .frame(height: 22)
                        .foregroundStyle(.white.opacity(0.55))
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .tracking(-0.43)
                        .frame(height: 22)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 12) {
                Button {
                    Task { await player.togglePlay() }
                } label: {
                    Image(systemName: player.status == .playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)

                GeometryReader { bar in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.35))
                        Capsule().fill(.white)
                            .frame(width: bar.size.width * player.progress)
                    }
                }
                .frame(height: 5)

                Text("\(Self.timeText(player.currentTime)) / \(Self.timeText(player.duration))")
                    .font(.system(size: 13).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(.horizontal, Size.contentSide)
        .padding(.top, contentTop)
    }

    private var compactContent: some View {
        HStack {
            Image(systemName: "waveform")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .symbolEffect(.variableColor.iterative, isActive: player.status == .playing)
            Spacer()
            Text(Self.timeText(max(0, player.duration - player.currentTime)))
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 16)
    }

    private func close() {
        player.stop()
        withAnimation(Size.spring) { phase = .island }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            onClosed()
        }
    }

    private static func timeText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.down))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
