import Foundation

public struct CalendarDayItem: Identifiable, Sendable, Hashable {
    public let id: String             // YYYY-MM-DD
    public let date: Date
    public let year: Int
    public let month: Int
    public let day: Int
    public let weekday: Int           // 1 = 周日 ... 7 = 周六
    public let isCurrentMonth: Bool
    public let isToday: Bool
    public let isWeekend: Bool

    public let lunar: LunarInfo
    public let solarTerm: String?
    public let holiday: HolidayRecord?
    public let gregorianFestival: String?
    public let lunarFestival: String?

    /// 格子内副标题显示优先级：传统节日 > 节气 > 公历节日 > 农历日期
    public func subtitle(showSolarTerms: Bool, showLunar: Bool) -> (text: String, kind: SubtitleKind) {
        if let f = lunarFestival {
            return (f, .festival)
        }
        if let g = gregorianFestival {
            return (g, .festival)
        }
        if showSolarTerms, let t = solarTerm {
            return (t, .solarTerm)
        }
        if showLunar {
            return (lunar.compactLabel, lunar.day == 1 ? .lunarMonth : .lunar)
        }
        return ("", .none)
    }

    /// 底部详情页展示的节日与节气标签集合
    public var tags: [String] {
        var result: [String] = []
        if let h = holiday {
            switch h.status {
            case .rest: result.append("\(h.name) · 休")
            case .work: result.append("\(h.name) · 班")
            }
        }
        if let f = lunarFestival, !result.contains(where: { $0.contains(f) }) {
            result.append(f)
        }
        if let g = gregorianFestival, !result.contains(where: { $0.contains(g) }) {
            result.append(g)
        }
        if let t = solarTerm {
            result.append(t)
        }
        return result
    }

    public enum SubtitleKind: Sendable, Hashable {
        case festival
        case solarTerm
        case lunarMonth
        case lunar
        case none
    }
}

public struct MonthGrid: Sendable {
    public let year: Int
    public let month: Int
    public let ganzhiYear: String
    public let zodiac: String
    public let days: [CalendarDayItem]
    public let weekdaySymbols: [String]
}

public enum WeekStartDay: Int, CaseIterable, Identifiable, Sendable {
    case monday = 2
    case sunday = 1

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .monday: return "周一"
        case .sunday: return "周日"
        }
    }
}

public enum MenuBarDisplayStyle: String, CaseIterable, Identifiable, Sendable {
    case iconOnly
    case iconAndDate
    case iconDateAndLunar

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .iconOnly: return "仅图标"
        case .iconAndDate: return "图标 + 日期"
        case .iconDateAndLunar: return "图标 + 日期 + 农历"
        }
    }
}

public enum AccentTheme: String, CaseIterable, Identifiable, Sendable {
    case jade
    case indigo
    case crimson
    case amber
    case system

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .jade: return "青玉"
        case .indigo: return "靛蓝"
        case .crimson: return "绯红"
        case .amber: return "琥珀"
        case .system: return "系统默认"
        }
    }
}
