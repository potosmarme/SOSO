import SwiftUI

struct ExhibitLockView: View {
    private static let lockedTitle = "옆의 스마트폰을 사용해 주세요!"
    private static let lockedBody = "옆 폰에서 소곤이를 만들어 보내면\n이 폰으로 도착해요."
    private static let waitingTitle = "곧 소곤이가 도착해요"
    private static let waitingBody = "옆 폰에서 소곤이를 만들고 있어요.\n조금만 기다려 주세요."

    private static let titleColor = Color(hex: 0x352F2E)
    private static let bodyColor = Color(hex: 0x999999)
    private static let characterWidth: CGFloat = 240

    @State private var bob = false
    @State private var showsStaff = false

    private var isUnlocked: Bool { ExhibitMode.shared.isUnlocked }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 14) {
                Spacer()
                SosoCharacter()
                    .frame(width: Self.characterWidth, height: Self.characterWidth / SosoCharacter.canvasRatio)
                    .offset(y: bob ? -6 : 0)
                    .padding(.bottom, 26)

                Text(isUnlocked ? Self.waitingTitle : Self.lockedTitle)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Self.titleColor)
                    .contentTransition(.opacity)

                Text(isUnlocked ? Self.waitingBody : Self.lockedBody)
                    .font(.system(size: 15))
                    .lineSpacing(3)
                    .foregroundStyle(Self.bodyColor)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                Spacer()
                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .animation(.easeInOut(duration: 0.3), value: isUnlocked)
        .staffTrigger(isPresented: $showsStaff)
        .sheet(isPresented: $showsStaff) { StaffPanel() }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
        }
    }
}

struct ExhibitIdleWarning: View {
    let seconds: Int

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()

            VStack(spacing: 8) {
                Text("곧 처음 화면으로 돌아가요")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color(hex: 0x352F2E))
                Text("\(seconds)초 뒤 처음부터 다시 시작해요.\n계속하려면 화면을 눌러 주세요.")
                    .font(.system(size: 14))
                    .lineSpacing(3)
                    .foregroundStyle(Color(hex: 0x767676))
                    .multilineTextAlignment(.center)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
            .padding(.horizontal, 40)
        }
        .environment(\.colorScheme, .light)
        .contentShape(Rectangle())
        .onTapGesture { ExhibitMode.shared.touched() }
    }
}

struct StaffPanel: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.dismiss) private var dismiss
    @State private var message: String?
    @State private var showsSamples = VoiceStore.includesSamples

    private var exhibit: ExhibitMode { ExhibitMode.shared }
    private var link: PeerLink { PeerLink.shared }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("역할", selection: Binding(
                        get: { exhibit.role },
                        set: { newRole in run { exhibit.change(to: newRole) } }
                    )) {
                        ForEach(ExhibitMode.Role.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("전시 역할")
                } footer: {
                    Text("A는 초기화되면 튜토리얼부터, B는 잠금 화면부터 시작해요. 바꾸면 이 폰이 바로 초기화돼요.")
                }

                Section("연결") {
                    LabeledContent("상태", value: link.isConnected ? "연결됨" : "찾는 중")
                    if link.isConnected {
                        LabeledContent("상대 폰", value: link.connectedNames.joined(separator: ", "))
                    }
                    if let event = link.lastEvent {
                        Text(event).font(.footnote).foregroundStyle(.secondary)
                    }
                    if exhibit.role == .locked {
                        LabeledContent("잠금", value: exhibit.isUnlocked ? "풀림" : "잠김")
                    }
                    Button("다시 연결하기") { link.restartDiscovery() }
                }

                Section("초기화") {
                    Button("두 폰 같이 초기화", role: .destructive) { run { exhibit.resetBothPhones() } }
                    Button("이 폰만 초기화") { run { exhibit.isOn ? exhibit.resetThisPhone() : flow.resetAll() } }
                    if exhibit.role == .locked, !exhibit.isUnlocked {
                        Button("이 폰 잠금 바로 풀기") { exhibit.unlockHere() }
                    }
                }

                Section {
                    Button("받은 목소리 흉내") { simulateReceive() }
                    Button("다음 질문으로") { skipQuestion() }
                    Toggle("앨범에 샘플 기록 보이기", isOn: $showsSamples)
                        .onChange(of: showsSamples) { _, on in VoiceStore.includesSamples = on }
                    if let message {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("테스트")
                } footer: {
                    Text("설정 화면 \"설정\" 글자나 B 잠금 화면을 빠르게 5번 탭하면 이 메뉴가 열려요.")
                }
            }
            .navigationTitle("스태프 메뉴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("닫기") { dismiss() } }
            }
        }
        .environment(\.colorScheme, .light)
    }

    private func run(_ action: @escaping () -> Void) {
        dismiss()
        Task {
            try? await Task.sleep(for: .seconds(0.35))
            action()
        }
    }

    private var target: Relationship? {
        flow.focusedRelationshipID.flatMap { flow.relationship($0) } ?? flow.relationships.first
    }

    private func skipQuestion() {
        guard let target else { message = "관계가 없어요"; return }
        QuestionBank.shared.advance(for: target.id)
        message = "\(target.name) 질문을 넘겼어요\n지금 질문: \(target.topic.replacingOccurrences(of: "\n", with: " "))"
    }

    private func simulateReceive() {
        guard let target else { message = "관계가 없어요"; return }
        if VoiceStore.shared.simulateReceived(relationshipID: target.id, question: target.topic) {
            _ = flow.receiveVoice(relationshipID: target.id)
            message = "\(target.name)에게서 목소리가 온 것처럼 넣었어요"
        } else {
            _ = flow.receiveVoice(relationshipID: target.id)
            message = "\(target.name) 카드에 봉투를 띄웠어요 (녹음 파일이 없어서 샘플로 열려요)"
        }
    }
}

extension View {
    func staffTrigger(isPresented: Binding<Bool>) -> some View {
        modifier(StaffTrigger(isPresented: isPresented))
    }
}

private struct StaffTrigger: ViewModifier {
    @Binding var isPresented: Bool
    @State private var taps: [Date] = []

    private static let count = 5
    private static let window: TimeInterval = 2

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded {
                let now = Date.now
                taps = taps.filter { now.timeIntervalSince($0) < Self.window } + [now]
                if taps.count >= Self.count {
                    taps = []
                    isPresented = true
                }
            })
    }
}
