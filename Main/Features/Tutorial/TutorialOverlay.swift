import SwiftUI

extension View {
    func tutorialTarget(_ target: TutorialTarget, cornerRadius: CGFloat = 12,
                        enabled: Bool = true, maxHeight: CGFloat? = nil) -> some View {
        background {
            if enabled {
                Color.clear
                    .onGeometryChange(for: CGRect.self) { geo in
                        geo.frame(in: .global)
                    } action: { rect in
                        var rect = rect
                        if let maxHeight { rect.size.height = min(rect.height, maxHeight) }
                        TutorialGuide.shared.frames[target] = TutorialTargetFrame(rect: rect, cornerRadius: cornerRadius)
                    }
            }
        }
    }
}

struct TutorialLayer: View {
    let steps: Set<TutorialGuide.Step>
    var onButton: (TutorialGuide.Step) -> Void = { _ in }
    var onSecondary: (TutorialGuide.Step) -> Void = { _ in }
    var onOutsideTap: (TutorialGuide.Step) -> Void = { _ in }

    private var guide: TutorialGuide { .shared }

    @State private var shownStep: TutorialGuide.Step?

    var body: some View {
        ZStack {
            if let step = guide.step, steps.contains(step) {
                if shownStep == step {
                    let scene = TutorialScript.scene(for: step, guide: guide)
                    TutorialOverlayView(
                        scene: scene,
                        target: scene.target.flatMap { guide.frames[$0] },
                        onButton: { onButton(step) },
                        onSecondary: { onSecondary(step) },
                        onOutsideTap: { onOutsideTap(step) }
                    )
                    .transition(.opacity)
                } else {
                    Color.white.opacity(0.001)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {}
                }
            }
        }
        .task(id: guide.step) {
            guard let step = guide.step, steps.contains(step) else {
                shownStep = nil
                return
            }
            if shownStep != step { shownStep = nil }
            let delay = TutorialScript.delay(for: step)
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            guard !Task.isCancelled, guide.step == step else { return }
            withAnimation(.easeInOut(duration: 0.25)) { shownStep = step }
        }
    }
}

struct TutorialOverlayView: View {
    let scene: TutorialScene
    let target: TutorialTargetFrame?
    let onButton: () -> Void
    let onSecondary: () -> Void
    let onOutsideTap: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let size = proxy.size
            let hole = holeRect(origin: origin)
            let radius = holeRadius

            ZStack {
                SpotlightShape(hole: hole, cornerRadius: radius)
                    .fill(Color.black.opacity(scene.dim), style: FillStyle(eoFill: true))
                    .contentShape(SpotlightShape(hole: hole, cornerRadius: radius), eoFill: true)
                    .onTapGesture { onOutsideTap() }

                if let caption = scene.caption, let hole {
                    captionView(caption, hole: hole, size: size)
                }

                if scene.title != nil || scene.button != nil {
                    centerCard
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
    }

    private func holeRect(origin: CGPoint) -> CGRect? {
        guard let target else { return nil }
        var rect = target.rect.offsetBy(dx: -origin.x, dy: -origin.y)
        if scene.holeScale != 1 {
            let w = rect.width * scene.holeScale
            let h = rect.height * scene.holeScale
            rect = CGRect(x: rect.midX - w / 2, y: rect.maxY - h, width: w, height: h)
        }
        return rect.insetBy(dx: -scene.holePadding, dy: -scene.holePadding)
    }

    private var holeRadius: CGFloat {
        guard let target else { return 0 }
        return target.cornerRadius * scene.holeScale + scene.holePadding
    }

    private func captionView(_ text: String, hole: CGRect, size: CGSize) -> some View {
        let above: Bool
        switch scene.captionSide {
        case .auto:  above = hole.midY > size.height * 0.5
        case .above: above = true
        case .below: above = false
        }
        let side: (Alignment, TextAlignment) =
            hole.midX < size.width * 0.3 ? (.leading, .leading)
            : hole.midX > size.width * 0.7 ? (.trailing, .trailing)
            : (.center, .center)
        let gap: CGFloat = 14

        return VStack(spacing: 0) {
            if above {
                Spacer(minLength: 0)
            } else {
                Color.clear.frame(height: max(0, hole.maxY + gap))
            }

            Text(text)
                .font(.system(size: 15, weight: .semibold))
                .lineSpacing(3)
                .multilineTextAlignment(side.1)
                .foregroundStyle(scene.darkCaption ? SosoColor.ctaDark : Color.white)
                .shadow(color: .black.opacity(scene.darkCaption ? 0 : 0.35), radius: 4, y: 1)
                .frame(maxWidth: .infinity, alignment: side.0)

            if above {
                Color.clear.frame(height: max(0, size.height - hole.minY + gap))
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 20)
        .allowsHitTesting(false)
    }

    private var centerCard: some View {
        VStack(spacing: 12) {
            if let title = scene.title {
                Text(title)
                    .font(.system(size: 22, weight: .bold))
                    .lineSpacing(4)
            }
            if let bodyText = scene.body {
                Text(bodyText)
                    .font(.system(size: 15))
                    .lineSpacing(4)
                    .opacity(0.9)
            }
            if let button = scene.button {
                Button(action: onButton) {
                    Text(button)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SosoColor.ctaDark)
                        .frame(width: 200, height: 52)
                        .background(Capsule().fill(Color.white))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 14)
            }
            if let secondary = scene.secondary {
                Button(action: onSecondary) {
                    Text(secondary)
                        .font(.system(size: 14, weight: .medium))
                        .underline()
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(0.9)
            }
        }
        .foregroundStyle(Color.white)
        .multilineTextAlignment(.center)
        .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
        .padding(.horizontal, 32)
    }
}

struct SpotlightShape: Shape {
    let hole: CGRect?
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        if let hole {
            let radius = min(cornerRadius, min(hole.width, hole.height) / 2)
            path.addRoundedRect(in: hole, cornerSize: CGSize(width: radius, height: radius), style: .continuous)
        }
        return path
    }
}
