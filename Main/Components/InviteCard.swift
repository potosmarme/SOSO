import SwiftUI

struct InviteCard: View {
    let invite: SyncMessage
    let onAccept: () -> Void
    let onLater: () -> Void

    private var appearance: Appearance { invite.appearance ?? .default }

    private var background: BackgroundOption {
        AppearanceCatalog.background(appearance.backgroundID)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    CardBackground(background: background, fallbackColor: SosoColor.albumChip)
                    SosoCharacter(color: appearance.characterColor)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                }
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 20))

                VStack(spacing: 6) {
                    Text("소곤이가 찾아왔어요")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(SosoColor.ctaDark)
                    Text("수락하면 상대와 같은 소곤이로\n목소리를 주고받을 수 있어요")
                        .font(.system(size: 14))
                        .foregroundStyle(SosoColor.textGray)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                VStack(spacing: 8) {
                    Button(action: onAccept) {
                        Text("수락하기")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(SosoColor.ctaDark))
                    }
                    if !ExhibitMode.shared.isOn {
                        Button(action: onLater) {
                            Text("나중에")
                                .font(.system(size: 14))
                                .foregroundStyle(SosoColor.textGray)
                                .padding(.vertical, 6)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
            )
            .padding(.horizontal, 28)
        }
        .environment(\.colorScheme, .light)
    }
}
