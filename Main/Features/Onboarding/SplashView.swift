import SwiftUI

struct SplashView: View {
    @Environment(AppFlow.self) private var flow

    private let showDuration: Duration = .seconds(1.8)

    static let background = Color(hex: 0x302527)

    @State private var appeared = false

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                Self.background

                Text("소중한 사람에게 소소한 한마디")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color(hex: 0xA7A7A7))
                    .position(x: w / 2, y: h * 0.281)

                let logoWidth = w * 0.471
                Image("splash_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: logoWidth)
                    .position(x: w / 2 + logoWidth * (42.0 / 740.0), y: h * 0.348)

                VStack {
                    Spacer()
                    Image("splash_character")
                        .resizable()
                        .scaledToFit()
                        .frame(width: w * 0.762)
                        .offset(y: appeared ? 0 : h * 0.06)
                        .opacity(appeared ? 1 : 0)
                }
                .frame(width: w, height: h)
            }
        }
        .ignoresSafeArea()
        .task {
            withAnimation(.spring(duration: 0.6, bounce: 0.25)) { appeared = true }
            try? await Task.sleep(for: showDuration)
            flow.finishSplash()
        }
    }
}

#Preview {
    SplashView()
        .environment(AppFlow())
}
