import Foundation

public enum CalendarEngine {
    private static let chinaTimeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
    private static let cachedGregorian: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = chinaTimeZone
        return cal
    }()

    public static func gregorianCalendar() -> Calendar {
        cachedGregorian
    }

    /// 构建指定年月的完整 6 行 × 7 列（42 格）日历网格
    public static func buildMonthGrid(
        year: Int,
        month: Int,
        weekStart: WeekStartDay = .monday,
        referenceToday: Date = Date()
    ) -> MonthGrid {
        let cal = gregorianCalendar()
        let todayComps = cal.dateComponents([.year, .month, .day], from: referenceToday)

        guard let firstOfMonth = cal.date(from: DateComponents(year: year, month: month, day: 1, hour: 12)) else {
            return MonthGrid(year: year, month: month, ganzhiYear: "", zodiac: "", days: [], weekdaySymbols: [])
        }

        let firstWeekday = cal.component(.weekday, from: firstOfMonth) // 1=Sun...7=Sat
        let leadingDays: Int
        switch weekStart {
        case .sunday:
            leadingDays = firstWeekday - 1
        case .monday:
            leadingDays = (firstWeekday + 5) % 7
        }

        let startDate = cal.date(byAdding: .day, value: -leadingDays, to: firstOfMonth) ?? firstOfMonth
        let items: [CalendarDayItem] = (0..<42).compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: offset, to: startDate) else { return nil }
            let comps = cal.dateComponents([.year, .month, .day, .weekday], from: date)
            let y = comps.year ?? year
            let m = comps.month ?? month
            let d = comps.day ?? 1
            let w = comps.weekday ?? 1

            let isCurrentMonth = (y == year && m == month)
            let isToday = (y == todayComps.year && m == todayComps.month && d == todayComps.day)
            let isWeekend = (w == 1 || w == 7)

            let lunar = LunarEngine.lunarInfo(for: date)
            let isEve = LunarEngine.isChineseNewYearsEve(date: date)
            let solarTerm = SolarTermEngine.solarTerm(year: y, month: m, day: d)
            let holiday = HolidayStore.statutoryHoliday(year: y, month: m, day: d)
            let gregorianFestival = HolidayStore.gregorianFestival(month: m, day: d)
            let lunarFestival = HolidayStore.lunarFestival(lunar: lunar, isNewYearsEve: isEve)

            return CalendarDayItem(
                id: HolidayStore.dateKey(year: y, month: m, day: d),
                date: date,
                year: y,
                month: m,
                day: d,
                weekday: w,
                isCurrentMonth: isCurrentMonth,
                isToday: isToday,
                isWeekend: isWeekend,
                lunar: lunar,
                solarTerm: solarTerm,
                holiday: holiday,
                gregorianFestival: gregorianFestival,
                lunarFestival: lunarFestival
            )
        }

        let header = LunarEngine.monthYearHeader(year: year, month: month)
        let symbols: [String] = weekStart == .monday
            ? ["一", "二", "三", "四", "五", "六", "日"]
            : ["日", "一", "二", "三", "四", "五", "六"]

        return MonthGrid(
            year: year,
            month: month,
            ganzhiYear: header.ganzhiYear,
            zodiac: header.zodiac,
            days: items,
            weekdaySymbols: symbols
        )
    }

    /// 计算给定日期的单项数据
    public static func dayItem(for date: Date, referenceToday: Date = Date()) -> CalendarDayItem {
        let cal = gregorianCalendar()
        let comps = cal.dateComponents([.year, .month, .day, .weekday], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        let w = comps.weekday ?? 1
        let noon = cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12)) ?? date

        let todayComps = cal.dateComponents([.year, .month, .day], from: referenceToday)
        let isToday = (y == todayComps.year && m == todayComps.month && d == todayComps.day)

        let lunar = LunarEngine.lunarInfo(for: noon)
        let isEve = LunarEngine.isChineseNewYearsEve(date: noon)

        return CalendarDayItem(
            id: HolidayStore.dateKey(year: y, month: m, day: d),
            date: noon,
            year: y,
            month: m,
            day: d,
            weekday: w,
            isCurrentMonth: true,
            isToday: isToday,
            isWeekend: (w == 1 || w == 7),
            lunar: lunar,
            solarTerm: SolarTermEngine.solarTerm(year: y, month: m, day: d),
            holiday: HolidayStore.statutoryHoliday(year: y, month: m, day: d),
            gregorianFestival: HolidayStore.gregorianFestival(month: m, day: d),
            lunarFestival: HolidayStore.lunarFestival(lunar: lunar, isNewYearsEve: isEve)
        )
    }

    /// 计算相对今天的天数描述，如 "今天"、"明天"、"3天后"、"2天前"
    public static func relativeDayLabel(for date: Date, referenceToday: Date = Date()) -> String {
        let cal = gregorianCalendar()
        let start = cal.startOfDay(for: referenceToday)
        let target = cal.startOfDay(for: date)
        let diff = cal.dateComponents([.day], from: start, to: target).day ?? 0
        switch diff {
        case 0: return "今天"
        case 1: return "明天"
        case 2: return "后天"
        case -1: return "昨天"
        case -2: return "前天"
        case let d where d > 0: return "\(d)天后"
        default: return "\(-diff)天前"
        }
    }

    public static func weekdayChinese(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "星期日"
        case 2: return "星期一"
        case 3: return "星期二"
        case 4: return "星期三"
        case 5: return "星期四"
        case 6: return "星期五"
        case 7: return "星期六"
        default: return ""
        }
    }

    public static func shiftMonth(year: Int, month: Int, delta: Int) -> (year: Int, month: Int) {
        let total = year * 12 + (month - 1) + delta
        let newYear = total / 12
        let newMonth = (total % 12) + 1
        return (newYear, newMonth)
    }
}
