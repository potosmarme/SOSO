import SwiftUI

struct RelationshipCard: View {
    let relationship: Relationship
    var onEnvelopeTap: (() -> Void)? = nil
    var surfaceHidden: Bool = false
    var nameTopRatio: CGFloat = 0.12

    static let expandDuration: Double = 0.5

    private var background: BackgroundOption {
        AppearanceCatalog.background(relationship.appearance.backgroundID)
    }

    private var character: CharacterOption {
        AppearanceCatalog.character(relationship.appearance.characterID)
    }

    private var surfaceSwitch: Animation? {
        surfaceHidden ? nil : .linear(duration: 0.01).delay(Self.expandDuration)
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width

            ZStack {
                CardSurface(background: background, fallbackColor: relationship.color, cardWidth: width)
                    .shadow(color: .black.opacity(0.12), radius: width * 0.04, y: width * 0.02)
                    .opacity(surfaceHidden ? 0 : 1)
                    .animation(surfaceSwitch, value: surfaceHidden)

                VStack(spacing: 0) {
                    Text(relationship.name)
                        .font(.system(size: width * 0.075, weight: .bold))
                        .foregroundStyle(background.textColor)
                        .padding(.top, width * nameTopRatio)
                        .opacity(surfaceHidden ? 0 : 1)
                        .animation(surfaceSwitch, value: surfaceHidden)

                    Spacer(minLength: 0)

                    CharacterView(character: character, size: width * 0.66, showsShadow: true, appearance: relationship.appearance)
                        .padding(.bottom, width * 0.13)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if relationship.hasNewMessage {
                Button {
                    onEnvelopeTap?()
                } label: {
                    envelopeBadge
                }
                .buttonStyle(.plain)
                .offset(x: 8, y: -8)
                .opacity(surfaceHidden ? 0 : 1)
                .animation(surfaceSwitch, value: surfaceHidden)
            }
        }
    }

    private var envelopeBadge: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)

            Image(systemName: "envelope.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(relationship.color)
        }
    }
}
