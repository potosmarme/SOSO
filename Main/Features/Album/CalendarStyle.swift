import SwiftUI

enum CalendarStyle {

    static let weekdayText   = Color.white.opacity(0.5)
    static let sundayText    = SosoColor.tagMiss
    static let dayText       = Color.white
    static let emptyDayText  = Color.white.opacity(0.4)
    static let selectedFill  = Color.white
    static let selectedText  = SosoColor.ctaDark
    static let todayRing     = Color.white.opacity(0.6)

    static let sentDot       = Color.white.opacity(0.75)
    static let unheardDot    = SosoColor.pointCoral

    static let listTitle     = Color.white
    static let listEmpty     = Color.white.opacity(0.5)
    static let rowFill       = Color.white.opacity(0.08)
    static let rowTitle      = Color.white
    static let rowSub        = Color.white.opacity(0.6)
    static let playIcon      = SosoColor.ctaDark
    static let progressTint  = Color.white
    static let tagChipText   = SosoColor.ctaDark

    static let sideInset: CGFloat = 20
    static let weekdayFontSize: CGFloat = 13
    static let weekdayToGrid: CGFloat = 10
    static let dayFontSize: CGFloat = 16
    static let dayCircle: CGFloat = 34
    static let cellHeight: CGFloat = 46
    static let rowSpacing: CGFloat = 4
    static let numberToDots: CGFloat = 3
    static let dotSize: CGFloat = 5
    static let dotSpacing: CGFloat = 3
    static let maxDots = 3

    static let gridToList: CGFloat = 18
    static let listTitleFontSize: CGFloat = 17
    static let listTitleToRows: CGFloat = 10
    static let rowGap: CGFloat = 8
    static let rowPadding: CGFloat = 12
    static let rowCorner: CGFloat = 16
    static let playSize: CGFloat = 38
}
