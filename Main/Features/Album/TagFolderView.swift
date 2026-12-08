import SwiftUI

struct TagFolderView: View {
    let relationship: Relationship
    let folder: AlbumFolder
    let month: AlbumMonth
    let records: [VoiceRecord]

    @State private var player = Player()
    @State private var playingID: String?
    @Environment(\.dismiss) private var dismiss

    private var guide: TutorialGuide { .shared }

    private var tutorialRowID: String? {
        if let id = guide.recordID, records.contains(where: { $0.id == id }) { return id }
        return records.first(where: { VoiceStore.shared.isPlayable($0) })?.id
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter
    }()

    var body: some View {
        ZStack {
            ScreenBackdrop()

            VStack(alignment: .leading, spacing: 0) {
                header

                ScrollView {
                    LazyVStack(spacing: Style.cardSpacing) {
                        if records.isEmpty {
                            Text("이 달에는 \(folder.label) 목소리가 없어요")
                                .font(.subheadline)
                                .foregroundStyle(SosoColor.textGray)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 60)
                        } else {
                            ForEach(records) { record in
                                card(record)
                            }
                        }
                    }
                    .padding(.horizontal, Style.screenSide)
                    .padding(.top, Style.headerToList)
                    .padding(.bottom, 40)
                }
                .scrollClipDisabled()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onDisappear {
            player.stop()
            playingID = nil
        }
        .onAppear {
            guard guide.step == .folder else { return }
            guide.go(tutorialRowID == nil ? .folderBack : .playRecord)
        }
        .onChange(of: guide.step) { _, step in
            if step == .dial { dismiss() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Style.titleToChips) {
            HStack(spacing: 6) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(SosoColor.ctaDark)
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Text(folder.label)
                    .font(.system(size: Style.titleSize, weight: .bold))
                    .foregroundStyle(SosoColor.ctaDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.leading, -8)

            HStack(spacing: 8) {
                chip("\(month.monthNumber)월")
                chip("\(relationship.name)의 목소리 \(records.count)개")
            }
        }
        .padding(.horizontal, Style.screenSide)
        .padding(.top, 8)
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: Style.chipFontSize))
            .foregroundStyle(SosoColor.textGray)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(SosoColor.albumChip))
    }

    private func tapPlay(_ record: VoiceRecord) {
        if playingID != record.id {
            guard let url = VoiceStore.shared.fileURL(of: record),
                  VoiceStore.shared.isPlayable(record) else { return }
            player.load(url)
            playingID = record.id
        }
        Task { await player.togglePlay() }
        if guide.step == .playRecord {
            Task {
                try? await Task.sleep(for: .seconds(2))
                guide.advance(from: .playRecord, to: .folderBack)
            }
        }
    }

    private func isPlaying(_ record: VoiceRecord) -> Bool {
        playingID == record.id && player.status == .playing
    }

    private func card(_ record: VoiceRecord) -> some View {
        let playable = VoiceStore.shared.isPlayable(record)
        let loaded = playingID == record.id

        return Button {
            tapPlay(record)
        } label: {
            VStack(alignment: .leading, spacing: Style.titleToDate) {
                HStack(alignment: .firstTextBaseline, spacing: Style.iconToTitle) {
                    Image(systemName: isPlaying(record) ? "pause.fill" : "play.fill")
                        .font(.system(size: Style.iconSize, weight: .bold))
                        .foregroundStyle(SosoColor.ctaDark)
                        .frame(width: Style.iconSize + 2)
                        .opacity(playable ? 1 : 0.3)

                    Text(record.question ?? "\(relationship.name)의 목소리")
                        .font(.system(size: Style.cardTitleSize, weight: .bold))
                        .foregroundStyle(SosoColor.ctaDark)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                HStack(spacing: 8) {
                    chip(Self.dateFormatter.string(from: record.date))

                    if loaded {
                        Text("\(timeText(player.currentTime)) / \(timeText(player.duration))")
                            .font(.system(size: Style.chipFontSize).monospacedDigit())
                            .foregroundStyle(SosoColor.textGray)
                    }
                }

                if folder == .custom, !record.customTags.isEmpty {
                    Text(record.customTags.map { "#\($0)" }.joined(separator: " "))
                        .font(.system(size: Style.chipFontSize, weight: .medium))
                        .foregroundStyle(SosoColor.textGray)
                        .lineLimit(1)
                }
            }
            .padding(.leading, Style.cardPaddingX)
            .padding(.trailing, 20)
            .padding(.vertical, Style.cardPaddingY)
            .frame(maxWidth: .infinity, minHeight: Style.cardMinHeight, alignment: .leading)
            .background(TagGlowCardBackground(color: folder.color))
        }
        .buttonStyle(.plain)
        .disabled(!playable)
        .tutorialTarget(.recordRow, cornerRadius: Style.cardCorner, enabled: record.id == tutorialRowID)
    }

    private func timeText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    enum Style {
        static let screenSide: CGFloat = 16
        static let titleSize: CGFloat = 32
        static let titleToChips: CGFloat = 10
        static let headerToList: CGFloat = 28
        static let chipFontSize: CGFloat = 12

        static let cardSpacing: CGFloat = 16
        static let cardCorner: CGFloat = 24
        static let cardMinHeight: CGFloat = 128
        static let cardPaddingX: CGFloat = 26
        static let cardPaddingY: CGFloat = 32
        static let iconSize: CGFloat = 16
        static let iconToTitle: CGFloat = 14
        static let cardTitleSize: CGFloat = 18
        static let titleToDate: CGFloat = 14

        static let glowStrength: Double = 0.45
    }
}

struct TagGlowCardBackground: View {
    let color: Color
    private typealias Style = TagFolderView.Style

    var body: some View {
        GeometryReader { geo in
            RoundedRectangle(cornerRadius: Style.cardCorner)
                .fill(SosoColor.albumCard)
                .overlay(
                    RadialGradient(
                        stops: [
                            .init(color: color.opacity(Style.glowStrength), location: 0),
                            .init(color: color.opacity(Style.glowStrength * 0.45), location: 0.45),
                            .init(color: color.opacity(0), location: 1)
                        ],
                        center: .bottom, startRadius: 0, endRadius: geo.size.height * 1.1
                    )
                    .scaleEffect(x: 1.8, y: 1, anchor: .bottom)
                )
                .clipShape(RoundedRectangle(cornerRadius: Style.cardCorner))
                .shadow(color: .black.opacity(0.07), radius: 18, y: 2)
        }
    }
}

#Preview {
    NavigationStack {
        TagFolderView(
            relationship: Relationship.samples[0],
            folder: .main(.miss),
            month: AlbumMonth(year: 2026, monthNumber: 11),
            records: VoiceRecord.samples.filter { $0.relationshipID == "mom" }
        )
    }
}
