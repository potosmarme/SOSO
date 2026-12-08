import SwiftUI

struct CalendarView: View {
    @Environment(AppFlow.self) private var flow

    let relationship: Relationship
    let month: AlbumMonth
    let records: [VoiceRecord]

    @State private var selectedDay: Int?
    @State private var player = Player()
    @State private var playingID: String?
    @State private var taggingRecord: VoiceRecord?

    private typealias Style = CalendarStyle

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ko_KR")
        calendar.firstWeekday = 1
        return calendar
    }()

    private static let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

    private static let dayTitleFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (E)"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "a h:mm"
        return formatter
    }()

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private var recordsByDay: [Int: [VoiceRecord]] {
        Dictionary(grouping: records) { Self.calendar.component(.day, from: $0.date) }
            .mapValues { $0.sorted { $0.date < $1.date } }
    }

    private func date(of day: Int) -> Date? {
        Self.calendar.date(from: DateComponents(year: month.year, month: month.monthNumber, day: day))
    }

    private var dayCount: Int {
        guard let first = date(of: 1),
              let range = Self.calendar.range(of: .day, in: .month, for: first) else { return 30 }
        return range.count
    }

    private var leadingBlanks: Int {
        guard let first = date(of: 1) else { return 0 }
        return Self.calendar.component(.weekday, from: first) - 1
    }

    private var cells: [Int?] {
        Array(repeating: nil, count: leadingBlanks) + (1...dayCount).map { Optional($0) }
    }

    private func isToday(_ day: Int) -> Bool {
        month == .current && Self.calendar.component(.day, from: .now) == day
    }

    private func pickDefaultDay() {
        stopPlaying()
        if let latest = recordsByDay.keys.max() {
            selectedDay = latest
        } else if month == .current {
            selectedDay = Self.calendar.component(.day, from: .now)
        } else {
            selectedDay = nil
        }
    }

    var body: some View {
        VStack(spacing: Style.gridToList) {
            VStack(spacing: Style.weekdayToGrid) {
                weekdayHeader
                LazyVGrid(columns: columns, spacing: Style.rowSpacing) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                        if let day {
                            dayCell(day)
                        } else {
                            Color.clear.frame(height: Style.cellHeight)
                        }
                    }
                }
            }
            .padding(.horizontal, Style.sideInset)

            dayList
        }
        .onAppear(perform: pickDefaultDay)
        .onChange(of: month) { _, _ in pickDefaultDay() }
        .onDisappear(perform: stopPlaying)
        .sensoryFeedback(.selection, trigger: selectedDay)
        .onChange(of: player.hasFinishedOnce) { _, finished in
            guard finished,
                  let id = playingID,
                  let record = records.first(where: { $0.id == id }),
                  isLocked(record) else { return }
            taggingRecord = record
        }
        .fullScreenCover(item: $taggingRecord) { record in
            HashtagView(
                relationship: relationship,
                buttonTitle: "저장",
                onBack: {
                    taggingRecord = nil
                },
                onConfirm: { mainTag, customTags in
                    VoiceStore.shared.setTags(record.id, main: mainTag, custom: customTags)
                    flow.markListened(record.relationshipID)
                    stopPlaying()
                    taggingRecord = nil
                }
            )
        }
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(Self.weekdays.enumerated()), id: \.offset) { index, label in
                Text(label)
                    .font(.system(size: Style.weekdayFontSize, weight: .medium))
                    .foregroundStyle(index == 0 ? Style.sundayText : Style.weekdayText)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayCell(_ day: Int) -> some View {
        let dayRecords = recordsByDay[day] ?? []
        let isSelected = selectedDay == day
        let today = isToday(day)
        let numberColor: Color = isSelected
            ? Style.selectedText
            : (dayRecords.isEmpty ? Style.emptyDayText : Style.dayText)

        return Button {
            withAnimation(.spring(duration: 0.3)) { selectedDay = day }
        } label: {
            VStack(spacing: Style.numberToDots) {
                Text("\(day)")
                    .font(.system(size: Style.dayFontSize, weight: (isSelected || today) ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(numberColor)
                    .frame(width: Style.dayCircle, height: Style.dayCircle)
                    .background(Circle().fill(isSelected ? Style.selectedFill : Color.clear))
                    .overlay(Circle().stroke((today && !isSelected) ? Style.todayRing : Color.clear, lineWidth: 1.5))
                dots(for: dayRecords)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Style.cellHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func dots(for dayRecords: [VoiceRecord]) -> some View {
        HStack(spacing: Style.dotSpacing) {
            ForEach(Array(dayRecords.prefix(Style.maxDots))) { record in
                Circle()
                    .fill(color(of: record))
                    .frame(width: Style.dotSize, height: Style.dotSize)
            }
        }
        .frame(height: Style.dotSize)
    }

    private func color(of record: VoiceRecord) -> Color {
        if record.isFromMe { return Style.sentDot }
        if isLocked(record) { return Style.unheardDot }
        return record.mainTag?.color ?? Style.sentDot
    }

    private func isLocked(_ record: VoiceRecord) -> Bool {
        !record.isFromMe && !record.isHeard
    }

    @ViewBuilder
    private var dayList: some View {
        if let selectedDay {
            let dayRecords = recordsByDay[selectedDay] ?? []
            VStack(alignment: .leading, spacing: Style.listTitleToRows) {
                Text(date(of: selectedDay).map { Self.dayTitleFormatter.string(from: $0) } ?? "")
                    .font(.system(size: Style.listTitleFontSize, weight: .bold))
                    .foregroundStyle(Style.listTitle)

                if dayRecords.isEmpty {
                    Text("이 날은 주고받은 목소리가 없어요")
                        .font(.subheadline)
                        .foregroundStyle(Style.listEmpty)
                        .padding(.top, 4)
                } else {
                    ScrollView {
                        VStack(spacing: Style.rowGap) {
                            ForEach(dayRecords) { record in
                                row(record)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .padding(.horizontal, Style.sideInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .id(month.id)
        }
    }

    private func row(_ record: VoiceRecord) -> some View {
        let locked = isLocked(record)
        let playable = VoiceStore.shared.isPlayable(record)
        let title = record.isFromMe ? "보낸 목소리" : (locked ? "아직 확인 안 한 추억" : "받은 목소리")
        let icon = isPlaying(record) ? "pause.fill" : "play.fill"

        return HStack(alignment: .top, spacing: 12) {
            Button {
                tapPlay(record)
            } label: {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Style.playIcon)
                    .frame(width: Style.playSize, height: Style.playSize)
                    .background(Circle().fill(color(of: record)))
            }
            .buttonStyle(.plain)
            .disabled(!playable)
            .opacity(playable ? 1 : 0.4)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Style.rowTitle)

                    if let tag = record.mainTag {
                        Text("#\(tag.label)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Style.tagChipText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(tag.color))
                    }

                    Spacer(minLength: 0)

                    Text(playingID == record.id
                         ? "\(timeText(player.currentTime)) / \(timeText(player.duration))"
                         : "\(Self.timeFormatter.string(from: record.date)) · \(timeText(record.duration))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Style.rowSub)
                }

                if locked {
                    Text("끝까지 들으면 마음 태그를 달 수 있어요")
                        .font(.caption)
                        .foregroundStyle(Style.unheardDot)
                }

                if let question = record.question {
                    Text(question)
                        .font(.caption)
                        .foregroundStyle(Style.rowSub)
                        .lineLimit(2)
                }

                if playingID == record.id {
                    ProgressView(value: player.progress)
                        .tint(Style.progressTint)
                }
            }
        }
        .padding(Style.rowPadding)
        .background(RoundedRectangle(cornerRadius: Style.rowCorner).fill(Style.rowFill))
    }

    private func tapPlay(_ record: VoiceRecord) {
        if playingID != record.id {
            guard let url = VoiceStore.shared.fileURL(of: record),
                  VoiceStore.shared.isPlayable(record) else { return }
            player.load(url)
            playingID = record.id
        }
        Task { await player.togglePlay() }
    }

    private func isPlaying(_ record: VoiceRecord) -> Bool {
        playingID == record.id && player.status == .playing
    }

    private func stopPlaying() {
        player.stop()
        playingID = nil
    }

    private func timeText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

#Preview {
    ZStack {
        SosoColor.ctaDark.ignoresSafeArea()
        CalendarView(
            relationship: Relationship.samples[0],
            month: AlbumMonth(year: 2026, monthNumber: 10),
            records: VoiceRecord.samples.filter {
                $0.relationshipID == "mom" && AlbumMonth(year: 2026, monthNumber: 10).contains($0.date)
            }
        )
    }
    .environment(AppFlow())
}
