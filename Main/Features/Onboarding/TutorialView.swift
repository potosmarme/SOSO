import SwiftUI

struct TutorialView: View {
    @Environment(AppFlow.self) private var flow

    @State private var page = 0

    private struct Page {
        let title: String
        let body: String
        let imageName: String
    }

    private let pages: [Page] = [
        Page(title: "소중한 사람의 목소리를\n한마디씩 모아두세요",
             body: "바쁜 일상 속에서도 목소리를\n오래 간직할 수 있어요.",
             imageName: "onboarding_1"),
        Page(title: "도착한 주제에 짧게 답해보세요",
             body: "10~20초면 충분해요.\n남기고 싶은 날에만 남겨도 괜찮아요.",
             imageName: "onboarding_2"),
        Page(title: "듣고 싶은 날의 목소리를\n언제든 다시 꺼내 들어요",
             body: "주고받은 목소리는 날짜와 감정별로\n앨범에 차곡차곡 쌓여요.",
             imageName: "onboarding_3")
    ]

    private var isLastPage: Bool { page == pages.count - 1 }

    private let titleColor = Color(hex: 0x352F2E)
    private let bodyColor  = Color(hex: 0x999999)
    private let pointColor = Color(hex: 0xB4543A)

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                Color.white

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        pageContent(pages[index], w: w, h: h)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                PageIndicator(count: pages.count, current: page)
                    .position(x: w / 2, y: h * 0.823)

                bottomButtons
                    .frame(width: w)
                    .position(x: w / 2, y: h * 0.929)
            }
        }
        .ignoresSafeArea()
        .sensoryFeedback(.selection, trigger: page)
    }

    private func pageContent(_ item: Page, w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            VStack(spacing: 14) {
                Text(item.title)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(titleColor)
                    .lineSpacing(4)
                Text(item.body)
                    .font(.system(size: 17))
                    .foregroundStyle(bodyColor)
                    .lineSpacing(3)
            }
            .multilineTextAlignment(.center)
            .position(x: w / 2, y: h * 0.231)

            Image(item.imageName)
                .resizable()
                .scaledToFit()
                .frame(width: w * 0.924)
                .position(x: w / 2, y: h * 0.557)
        }
        .frame(width: w, height: h)
    }

    @ViewBuilder
    private var bottomButtons: some View {
        if isLastPage {
            Button {
                flow.finishTutorial()
            } label: {
                Text("시작하기")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 57)
                    .background(RoundedRectangle(cornerRadius: 22).fill(pointColor))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .transition(.opacity)
        } else {
            HStack {
                Button("건너뛰기") {
                    flow.finishTutorial()
                }
                .foregroundStyle(Color.black)

                Spacer()

                Button("다음") {
                    withAnimation(.easeInOut(duration: 0.3)) { page += 1 }
                }
                .foregroundStyle(pointColor)
            }
            .font(.system(size: 18))
            .buttonStyle(.plain)
            .padding(.horizontal, 40)
            .transition(.opacity)
        }
    }
}

private struct PageIndicator: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 12) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill(index == current ? Color.white : Color(hex: 0xCECED1))
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 26)
        .background(Capsule().fill(Color(hex: 0xAEAEB2)))
        .animation(.easeInOut(duration: 0.2), value: current)
    }
}

#Preview {
    TutorialView()
        .environment(AppFlow())
}
