import SwiftUI

enum SosoTextStyle {
    case largeTitleBold
    case title2Bold
    case bodyRegular
    case subheadRegular
    case caption2Regular
    case headlineSemibold

    var size: CGFloat {
        switch self {
        case .largeTitleBold: 32
        case .title2Bold: 24
        case .bodyRegular, .subheadRegular: 16
        case .caption2Regular: 11
        case .headlineSemibold: 17
        }
    }

    var weight: Font.Weight {
        switch self {
        case .largeTitleBold, .title2Bold: .bold
        case .headlineSemibold: .semibold
        default: .regular
        }
    }

    var lineHeight: CGFloat {
        switch self {
        case .largeTitleBold: 41
        case .title2Bold: 28
        case .bodyRegular: 22
        case .subheadRegular: 20
        case .caption2Regular: 13
        case .headlineSemibold: 22
        }
    }

    var tracking: CGFloat {
        switch self {
        case .largeTitleBold: 0.4
        case .title2Bold: -0.26
        case .bodyRegular: -0.43
        case .subheadRegular: -0.23
        case .caption2Regular: 0.06
        case .headlineSemibold: -0.43
        }
    }

    var extraLineSpacing: CGFloat { max(0, lineHeight - size * 1.19) }
}

extension View {
    func sosoText(_ style: SosoTextStyle) -> some View {
        self
            .font(.system(size: style.size, weight: style.weight))
            .tracking(style.tracking)
            .lineSpacing(style.extraLineSpacing)
    }
}

struct SosoCTAButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    static let height: CGFloat = 54
    static let cornerRadius: CGFloat = 14
    static let sideInset: CGFloat = 16

    var body: some View {
        Button(action: action) {
            Text(title)
                .sosoText(.headlineSemibold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .background(
                    RoundedRectangle(cornerRadius: Self.cornerRadius)
                        .fill(isEnabled ? SosoColor.ctaDark : SosoColor.ctaDisabled)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .animation(.easeInOut(duration: 0.2), value: isEnabled)
    }
}
