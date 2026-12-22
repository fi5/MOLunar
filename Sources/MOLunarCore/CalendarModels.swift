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

public enum MenuBarDateFormat: String, CaseIterable, Identifiable, Sendable {
    case slash
    case dash
    case chinese

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .slash: return "12/21（斜杠）"
        case .dash: return "12-21（短横线）"
        case .chinese: return "12月21日（同系统）"
        }
    }
}

public enum MenuBarWeekdayFormat: String, CaseIterable, Identifiable, Sendable {
    case withPrefix
    case short

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .withPrefix: return "周一（带周）"
        case .short: return "一（极简）"
        }
    }
}

public struct MenuBarDisplayOptions: Sendable, Equatable {
    public var showIcon: Bool
    public var showDate: Bool
    public var dateFormat: MenuBarDateFormat
    public var showWeekday: Bool
    public var weekdayFormat: MenuBarWeekdayFormat
    public var showLunar: Bool
    public var showFestival: Bool
    public var showHolidayBadge: Bool

    public init(
        showIcon: Bool = true,
        showDate: Bool = true,
        dateFormat: MenuBarDateFormat = .chinese,
        showWeekday: Bool = true,
        weekdayFormat: MenuBarWeekdayFormat = .withPrefix,
        showLunar: Bool = false,
        showFestival: Bool = false,
        showHolidayBadge: Bool = false
    ) {
        self.showIcon = showIcon
        self.showDate = showDate
        self.dateFormat = dateFormat
        self.showWeekday = showWeekday
        self.weekdayFormat = weekdayFormat
        self.showLunar = showLunar
        self.showFestival = showFestival
        self.showHolidayBadge = showHolidayBadge
    }

    /// 没有任何文字且关闭图标时，自动回退显示图标避免菜单栏入口消失
    public var effectiveShowIcon: Bool {
        showIcon || (!showDate && !showWeekday && !showLunar && !showFestival && !showHolidayBadge)
    }

    public static func formatTitle(for date: Date, options: MenuBarDisplayOptions) -> String {
        let item = CalendarEngine.dayItem(for: date)
        var parts: [String] = []

        if options.showDate {
            switch options.dateFormat {
            case .slash:
                parts.append("\(item.month)/\(item.day)")
            case .dash:
                parts.append("\(item.month)-\(item.day)")
            case .chinese:
                parts.append("\(item.month)月\(item.day)日")
            }
        }

        if options.showWeekday {
            let shortText: String = {
                switch item.weekday {
                case 1: return "日"
                case 2: return "一"
                case 3: return "二"
                case 4: return "三"
                case 5: return "四"
                case 6: return "五"
                case 7: return "六"
                default: return ""
                }
            }()
            if !shortText.isEmpty {
                switch options.weekdayFormat {
                case .withPrefix:
                    parts.append("周\(shortText)")
                case .short:
                    parts.append(shortText)
                }
            }
        }

        if options.showLunar {
            parts.append("\(item.lunar.monthName)\(item.lunar.dayName)")
        }

        if options.showFestival {
            if let festival = item.lunarFestival ?? item.gregorianFestival ?? item.solarTerm {
                parts.append(festival)
            }
        }

        if options.showHolidayBadge, let holiday = item.holiday {
            switch holiday.status {
            case .rest: parts.append("休")
            case .work: parts.append("班")
            }
        }

        return parts.joined(separator: " ")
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
