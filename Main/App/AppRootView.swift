import SwiftUI

struct AppRootView: View {
    @State private var flow = AppFlow()

    var body: some View {
        Group {
            switch flow.screen {
            case .splash:
                SplashView()
            case .addRelationship:
                AddRelationshipView()
            case .setupCharacter:
                SetupCharacterView()
            case .setupIntro:
                SetupIntroView()
            case .setupBackground:
                SetupBackgroundView()
            case .tutorial:
                TutorialView()
            case .customize(let relationshipID):
                CustomizeView(relationshipID: relationshipID)
            case .home:
                MainTabView()
            case .exhibitOnboarding:
                ExhibitOnboardingPlaceholder()
            case .exhibitLock:
                ExhibitLockView()
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.3), value: flow.screen)
        .overlay {
            if flow.canShowInvite, let invite = flow.incomingInvite {
                InviteCard(invite: invite,
                           onAccept: { flow.startAcceptingInvite() },
                           onLater: { flow.dismissInvite() })
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: flow.canShowInvite)
        .overlay {
            if let seconds = ExhibitMode.shared.countdown {
                ExhibitIdleWarning(seconds: seconds)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: ExhibitMode.shared.countdown == nil)
        .environment(flow)
        .task {
            PeerLink.shared.onReceive = { relationshipID in
                flow.receiveVoice(relationshipID: relationshipID)
            }
            PeerLink.shared.onMessage = { message in
                if ExhibitMode.shared.handle(message) { return }
                flow.handle(message)
            }
            PeerLink.shared.onConnected = {
                flow.syncAll()
                ExhibitMode.shared.peerConnected()
            }
            PeerLink.shared.start()
        }
        .task {
            ExhibitMode.shared.onReset = { flow.resetAll() }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                ExhibitMode.shared.installTouchWatcher()
                ExhibitMode.shared.tick()
            }
        }
        .preferredColorScheme(colorScheme)
    }

    private var colorScheme: ColorScheme {
        switch flow.screen {
        case .addRelationship, .setupCharacter, .setupIntro, .setupBackground, .tutorial, .exhibitOnboarding, .exhibitLock:
            return .light
        default:
            return .dark
        }
    }
}

private struct ExhibitOnboardingPlaceholder: View {
    @Environment(AppFlow.self) private var flow

    private static let title = "이번엔 진짜로 보내 볼까요?"
    private static let message = "옆에 있는 폰과 연결되어 있어요.\n보낸 목소리가 바로 도착해요."
    private static let buttonTitle = "시작하기"

    private static let titleColor = Color(hex: 0x352F2E)
    private static let bodyColor  = Color(hex: 0x999999)
    private static let pointColor = Color(hex: 0xB4543A)
    private static let titleY: CGFloat = 0.202
    private static let messageY: CGFloat = 0.254
    private static let imageY: CGFloat = 0.559
    private static let buttonY: CGFloat = 0.928
    private static let imageWidth: CGFloat = 0.725
    private static let buttonInset: CGFloat = 24
    private static let buttonHeight: CGFloat = 54
    private static let buttonRadius: CGFloat = 14

    @State private var appeared = false

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                Color.white

                Text(Self.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Self.titleColor)
                    .position(x: w / 2, y: h * Self.titleY)

                Text(Self.message)
                    .font(.system(size: 15))
                    .lineSpacing(3)
                    .foregroundStyle(Self.bodyColor)
                    .multilineTextAlignment(.center)
                    .position(x: w / 2, y: h * Self.messageY)

                Image("exhibit_onboarding")
                    .resizable()
                    .scaledToFit()
                    .frame(width: w * Self.imageWidth)
                    .position(x: w / 2, y: h * Self.imageY)
                    .scaleEffect(appeared ? 1 : 0.96)
                    .opacity(appeared ? 1 : 0)

                Button {
                    flow.finishExhibitOnboarding()
                } label: {
                    Text(Self.buttonTitle)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: Self.buttonHeight)
                        .background(RoundedRectangle(cornerRadius: Self.buttonRadius).fill(Self.pointColor))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Self.buttonInset)
                .position(x: w / 2, y: h * Self.buttonY)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeOut(duration: 0.5).delay(0.15)) { appeared = true }
        }
    }
}

#Preview {
    AppRootView()
}
