import SwiftUI

struct RelationshipAlbumView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.dismiss) private var dismiss

    let relationship: Relationship
    @State private var currentID: String?

    @State private var selectedMonth: AlbumMonth = .current
    @State private var dialPosition: Double = Double(AlbumMonth.current.monthNumber - 1)
    @State private var dialDragStart: Double?
    @State private var isCalendarOpen = false
    @State private var dragOffset: CGFloat = 0
    @State private var isPickerOpen = false
    @State private var pickerAppeared = false
    @State private var pinnedFolder: AlbumFolder?

    private var guide: TutorialGuide { .shared }

    private var folders: [AlbumFolder] {
        guard let pinnedFolder else { return AlbumFolder.allCases }
        return [pinnedFolder] + AlbumFolder.allCases.filter { $0 != pinnedFolder }
    }

    private var current: Relationship {
        currentID.flatMap { flow.relationship($0) } ?? relationship
    }

    private var allRecords: [VoiceRecord] { AlbumData.records(for: current.id) }

    private var receivedInMonth: [VoiceRecord] {
        allRecords.filter { !$0.isFromMe && selectedMonth.contains($0.date) }
    }

    private var recordsInMonth: [VoiceRecord] {
        allRecords.filter { selectedMonth.contains($0.date) }
    }

    private func records(in folder: AlbumFolder) -> [VoiceRecord] {
        receivedInMonth.filter { folder.contains($0) }.sorted { $0.date > $1.date }
    }

    var body: some View {
        GeometryReader { proxy in
            let closedHeight: CGFloat = 120
            let openHeight: CGFloat = proxy.size.height * 0.78

            ZStack(alignment: .bottom) {
                Color.white.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: Layout.headerToCards) {
                        header
                        folderStack
                    }
                    .padding(.horizontal, Layout.sideMargin)
                    .padding(.top, Layout.headerTop)
                    .padding(.bottom, closedHeight + 24)
                }
                .scrollIndicators(.hidden)

                monthPanel(height: isCalendarOpen ? openHeight : closedHeight)
                    .tutorialTarget(.monthDial, cornerRadius: 30)

                if isPickerOpen {
                    relationshipPicker
                        .transition(.opacity)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: AlbumFolder.self) { folder in
            TagFolderView(
                relationship: current,
                folder: folder,
                month: selectedMonth,
                records: records(in: folder)
            )
        }
        .sensoryFeedback(.selection, trigger: selectedMonth)
        .sensoryFeedback(.selection, trigger: currentID)
        .sensoryFeedback(.impact(weight: .light), trigger: isCalendarOpen)
        .onAppear {
            jumpToLatestMonth()
            if guide.step == .albumPick, current.id == guide.relationshipID {
                pinnedFolder = guide.folder
                guide.go(.folder)
            }
        }
        .onChange(of: currentID) { _, _ in jumpToLatestMonth() }
        .onChange(of: isCalendarOpen) { _, open in
            guard open, guide.step == .dial else { return }
            guide.finish()
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                flow.showExhibitOnboarding()
            }
        }
        .task(id: guide.step) {
            guard guide.step == .dial else { return }
            while !Task.isCancelled, guide.step == .dial {
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled, guide.step == .dial, dragOffset == 0, !isCalendarOpen else { continue }
                withAnimation(.easeInOut(duration: 0.4)) { dragOffset = -Self.calendarHintLift }
                try? await Task.sleep(for: .seconds(0.45))
                guard !isCalendarOpen else { continue }
                withAnimation(.spring(duration: 0.5, bounce: 0.35)) { dragOffset = 0 }
            }
        }
    }

    private func jumpToLatestMonth() {
        selectedMonth = .current
        dialPosition = Double(AlbumMonth.current.monthNumber - 1)
    }

    private enum Layout {
        static let sideMargin: CGFloat = 16
        static let headerTop: CGFloat = 8
        static let headerToCards: CGFloat = 36
        static let cardRatio: CGFloat = 1.2
        static let visibleStrip: CGFloat = 170
        static let cornerRadius: CGFloat = 28
        static let titleInset: CGFloat = 26
        static let titleTop: CGFloat = 26
        static let titleToChip: CGFloat = 12
    }

    private var header: some View {
        Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { isPickerOpen.toggle() }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 20, weight: .bold))
                    .rotationEffect(.degrees(isPickerOpen ? 180 : 0))
                Text(current.name)
                    .font(.system(size: 28, weight: .bold))
            }
            .foregroundStyle(SosoColor.ctaDark)
            .padding(.leading, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isPickerOpen)
    }

    private let pickerStagger: Double = 0.05

    private var relationshipPicker: some View {
        let others = flow.relationships.filter { $0.id != current.id }
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture { closePicker() }

            VStack(alignment: .leading, spacing: 22) {
                header
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(others.enumerated()), id: \.element.id) { index, item in
                        Button {
                            currentID = item.id
                            closePicker()
                        } label: {
                            Text(item.name)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(SosoColor.ctaDark.opacity(0.75))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .opacity(pickerAppeared ? 1 : 0)
                        .offset(y: pickerAppeared ? 0 : -18)
                        .animation(.spring(duration: 0.4, bounce: 0.2)
                            .delay(Double(index) * pickerStagger), value: pickerAppeared)
                    }

                    Button("모든 관계 보기") { dismiss() }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(SosoColor.textGray)
                        .padding(.top, 6)
                        .opacity(pickerAppeared ? 1 : 0)
                        .animation(.easeOut.delay(Double(others.count) * pickerStagger), value: pickerAppeared)
                }
                .padding(.leading, 38)
            }
            .padding(.horizontal, Layout.sideMargin)
            .padding(.top, Layout.headerTop)
        }
        .onAppear { pickerAppeared = true }
        .onDisappear { pickerAppeared = false }
    }

    private func closePicker() {
        withAnimation(.spring(duration: 0.3, bounce: 0.1)) { isPickerOpen = false }
    }

    private var folderStack: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let cardHeight = width / Layout.cardRatio
            VStack(spacing: -(cardHeight - Layout.visibleStrip)) {
                ForEach(folders) { folder in
                    NavigationLink(value: folder) {
                        TagAlbumCard(folder: folder,
                                     count: records(in: folder).count,
                                     height: cardHeight)
                    }
                    .buttonStyle(PressScaleStyle())
                    .tutorialTarget(.folderCard, cornerRadius: Layout.cornerRadius,
                                    enabled: folder == pinnedFolder, maxHeight: Layout.visibleStrip)
                }
            }
        }
        .frame(height: stackHeight)
    }

    private var stackHeight: CGFloat {
        let width = UIScreen.main.bounds.width - Layout.sideMargin * 2
        let cardHeight = width / Layout.cardRatio
        let count = CGFloat(AlbumFolder.allCases.count)
        return Layout.visibleStrip * (count - 1) + cardHeight
    }

    struct TagAlbumCard: View {
        let folder: AlbumFolder
        let count: Int
        let height: CGFloat

        var body: some View {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(SosoColor.albumCard)
                    .overlay(
                        RadialGradient(
                            stops: [
                                .init(color: folder.color, location: 0),
                                .init(color: folder.color.opacity(0.55), location: 0.4),
                                .init(color: folder.color.opacity(0), location: 1)
                            ],
                            center: .bottom, startRadius: 0, endRadius: height * 0.8
                        )
                        .scaleEffect(x: 1.35, y: 1, anchor: .bottom)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
                    .shadow(color: .black.opacity(0.10), radius: 16, y: -2)

                VStack(alignment: .leading, spacing: Layout.titleToChip) {
                    Text(folder.label)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(SosoColor.ctaDark)

                    Text(count > 0 ? "\(count)개" : "아직 없어요")
                        .font(.system(size: 13, weight: count > 0 ? .semibold : .regular))
                        .foregroundStyle(count > 0 ? Color.white : SosoColor.textGray)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(count > 0 ? SosoColor.albumChipDark : SosoColor.albumChip))
                }
                .padding(.leading, Layout.titleInset)
                .padding(.top, Layout.titleTop)
            }
            .frame(height: height)
            .contentShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
        }
    }

    struct PressScaleStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.98 : 1)
                .animation(.spring(duration: 0.25), value: configuration.isPressed)
        }
    }

    static let calendarHintLift: CGFloat = 20

    private static let monthGray = SosoColor.dotGray

    private func monthPanel(height: CGFloat) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.45))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)

                monthDial
                    .frame(height: MonthDial.areaHeight)
            }
            .contentShape(Rectangle())
            .simultaneousGesture(panelDragGesture)

            if isCalendarOpen {
                CalendarView(relationship: current, month: selectedMonth, records: recordsInMonth)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: max(80, height - dragOffset))
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30)
                .fill(SosoColor.ctaDark)
                .shadow(color: .black.opacity(0.12), radius: 10, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
        .animation(.spring(duration: 0.4, bounce: 0.15), value: isCalendarOpen)
    }

    private var panelDragGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard dialDragStart == nil,
                      abs(value.translation.height) > abs(value.translation.width) else { return }
                dragOffset = value.translation.height
            }
            .onEnded { value in
                guard abs(value.translation.height) > abs(value.translation.width) else {
                    withAnimation(.spring(duration: 0.3)) { dragOffset = 0 }
                    return
                }
                withAnimation(.spring(duration: 0.4, bounce: 0.15)) {
                    if value.translation.height < -60 { isCalendarOpen = true }
                    if value.translation.height > 60 { isCalendarOpen = false }
                    dragOffset = 0
                }
            }
    }

    private enum MonthDial {
        static let slotWidth: CGFloat = 66
        static let fontSize: CGFloat = 24
        static let dotSpacing: CGFloat = 6
        static let areaHeight: CGFloat = 105
        static let nudgeY: CGFloat = 0
        static let fadeSlots: Double = 3
        static let edgeScale: Double = 0.75
        static let edgeOpacity: Double = 0.35
        static let edgeBlur: CGFloat = 3
        static let maxFlingSlots: Double = 3
        static let sharpSlots: Double = 1
        static let otherOpacity: Double = 0.8
        static let edgeFadeWidth: CGFloat = 0.18
        static let visibleRange = -5...5
    }

    private func month(forSlot slot: Int) -> AlbumMonth {
        let number = ((slot % 12) + 12) % 12 + 1
        return AlbumMonth(year: AlbumMonth.current.year, monthNumber: number)
    }

    private var monthDial: some View {
        let center = Int(dialPosition.rounded())

        return ZStack {
            ForEach(MonthDial.visibleRange.map { center + $0 }, id: \.self) { slot in
                let month = self.month(forSlot: slot)
                let isOn = month == selectedMonth
                let distance = abs(Double(slot) - dialPosition)
                let fade = max(0, 1 - distance / MonthDial.fadeSlots)

                VStack(spacing: MonthDial.dotSpacing) {
                    Text(month.label)
                        .font(.system(size: MonthDial.fontSize, weight: isOn ? .bold : .regular))
                        .monospacedDigit()
                    Circle()
                        .frame(width: 5, height: 5)
                }
                .foregroundStyle(isOn ? Color.white : Self.monthGray)
                .frame(width: MonthDial.slotWidth)
                .contentShape(Rectangle())
                .scaleEffect(MonthDial.edgeScale + (1 - MonthDial.edgeScale) * fade)
                .opacity((MonthDial.edgeOpacity + (1 - MonthDial.edgeOpacity) * fade)
                         * (isOn ? 1 : MonthDial.otherOpacity))
                .blur(radius: MonthDial.edgeBlur
                      * min(1, max(0, (distance - MonthDial.sharpSlots) / (MonthDial.fadeSlots - MonthDial.sharpSlots))))
                .offset(x: CGFloat(Double(slot) - dialPosition) * MonthDial.slotWidth)
                .onTapGesture {
                    withAnimation(.spring(duration: 0.35)) { dialPosition = Double(slot) }
                    selectedMonth = month
                }
            }
        }
        .offset(y: MonthDial.nudgeY)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: MonthDial.edgeFadeWidth),
                    .init(color: .black, location: 1 - MonthDial.edgeFadeWidth),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .leading, endPoint: .trailing
            )
        )
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    guard dialDragStart != nil
                            || abs(value.translation.width) > abs(value.translation.height) else { return }
                    if dialDragStart == nil { dialDragStart = dialPosition }
                    var instant = Transaction()
                    instant.disablesAnimations = true
                    withTransaction(instant) {
                        dialPosition = (dialDragStart ?? 0) - Double(value.translation.width / MonthDial.slotWidth)
                    }
                    let live = month(forSlot: Int(dialPosition.rounded()))
                    if live != selectedMonth { selectedMonth = live }
                }
                .onEnded { value in
                    guard let start = dialDragStart else { return }
                    dialDragStart = nil
                    let released = start - Double(value.translation.width / MonthDial.slotWidth)
                    let predicted = start - Double(value.predictedEndTranslation.width / MonthDial.slotWidth)
                    let limit = max(MonthDial.maxFlingSlots, abs(released - start))
                    let target = min(max(predicted, start - limit), start + limit).rounded()
                    withAnimation(.spring(duration: 0.4, bounce: 0.1)) { dialPosition = target }
                    selectedMonth = month(forSlot: Int(target))
                }
        )
    }
}

struct AlbumMonth: Hashable, Comparable, Identifiable {
    let year: Int
    let monthNumber: Int

    var id: String { "\(year)-\(monthNumber)" }
    var label: String { String(format: "%02d", monthNumber) }

    init(year: Int, monthNumber: Int) {
        self.year = year
        self.monthNumber = monthNumber
    }

    init(date: Date) {
        let parts = Calendar.current.dateComponents([.year, .month], from: date)
        self.init(year: parts.year ?? 2026, monthNumber: parts.month ?? 1)
    }

    static var current: AlbumMonth { AlbumMonth(date: .now) }

    func contains(_ date: Date) -> Bool { AlbumMonth(date: date) == self }

    static func < (a: AlbumMonth, b: AlbumMonth) -> Bool {
        (a.year, a.monthNumber) < (b.year, b.monthNumber)
    }
}

#Preview {
    NavigationStack {
        RelationshipAlbumView(relationship: Relationship.samples[0])
    }
    .environment(AppFlow())
}
