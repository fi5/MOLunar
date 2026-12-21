import Foundation

/// 农历日期与干支信息
public struct LunarInfo: Sendable, Hashable {
    public let lunarYear: Int          // 农历年（如 2026）
    public let cyclicYearIndex: Int    // 1..60 甲子序号
    public let month: Int              // 1..12
    public let isLeapMonth: Bool       // 是否闰月
    public let day: Int                // 1..30

    public let ganzhiYear: String      // 如 "丙午"
    public let ganzhiMonth: String     // 如 "庚子"
    public let ganzhiDay: String       // 如 "戊辰"
    public let zodiac: String          // 如 "马"
    public let monthName: String       // 如 "冬月" / "闰六月"
    public let dayName: String         // 如 "十三" / "初一"

    /// 完整显示，如 "农历丙午年 · 冬月十三"
    public var fullDescription: String {
        "农历\(ganzhiYear)年 · \(monthName)\(dayName)"
    }

    /// 紧凑副标题，如 "初一" 时显示月份名（如 "冬月"）
    public var compactLabel: String {
        if day == 1 {
            return monthName
        }
        return dayName
    }
}

public enum LunarEngine {
    public static let heavenlyStems = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    public static let earthlyBranches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]
    public static let zodiacAnimals = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]

    public static let monthNames = [
        "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月"
    ]

    public static let dayNames = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    private static let chinaTimeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
    private static let calendarLock = NSLock()
    private static let cachedChineseCalendar: Calendar = {
        var cal = Calendar(identifier: .chinese)
        cal.timeZone = chinaTimeZone
        return cal
    }()
    private static let cachedGregorianCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = chinaTimeZone
        return cal
    }()

    private static func makeChineseCalendar() -> Calendar {
        calendarLock.lock()
        defer { calendarLock.unlock() }
        return cachedChineseCalendar
    }

    private static func makeGregorianCalendar() -> Calendar {
        calendarLock.lock()
        defer { calendarLock.unlock() }
        return cachedGregorianCalendar
    }

    /// 获取指定公历日期的农历与干支信息
    public static func lunarInfo(for date: Date) -> LunarInfo {
        let chinese = makeChineseCalendar()
        let gregorian = makeGregorianCalendar()

        // Normalize to noon Asia/Shanghai to avoid any DST/midnight edge issues
        let gComps = gregorian.dateComponents([.year, .month, .day], from: date)
        let noonDate = gregorian.date(from: DateComponents(year: gComps.year, month: gComps.month, day: gComps.day, hour: 12)) ?? date

        let cComps = chinese.dateComponents([.era, .year, .month, .day], from: noonDate)
        let cycleYear = cComps.year ?? 1 // 1..60
        let era = cComps.era ?? 78
        let lunarYear = (era - 1) * 60 + cycleYear - 2637 + 1 // Approximate Gregorian-aligned year number
        let month = cComps.month ?? 1
        let isLeap = cComps.isLeapMonth ?? false
        let day = cComps.day ?? 1

        // 干支年（以农历年计）
        let yearIdx = (cycleYear - 1 + 60) % 60
        let ganzhiYear = heavenlyStems[yearIdx % 10] + earthlyBranches[yearIdx % 12]
        let zodiac = zodiacAnimals[yearIdx % 12]

        // 干支月（五虎遁法，按节气月更精确）
        let gYear = gComps.year ?? 2026
        let gMonth = gComps.month ?? 1
        let gDay = gComps.day ?? 1
        let solarMonthIndex = approximateSolarMonthIndex(year: gYear, month: gMonth, day: gDay)
        let yearStemForSolarMonth: Int
        if gMonth == 1 || (gMonth == 2 && solarMonthIndex == 11) {
            // Before Lichun belongs to previous ganzhi year for month pillar
            yearStemForSolarMonth = ((gYear - 4 - 1) % 10 + 10) % 10
        } else {
            yearStemForSolarMonth = ((gYear - 4) % 10 + 10) % 10
        }
        let monthStemBase = ((yearStemForSolarMonth % 5) * 2 + 2) % 10
        let monthStem = (monthStemBase + solarMonthIndex) % 10
        let monthBranch = (solarMonthIndex + 2) % 12 // 寅(2)起正月
        let ganzhiMonth = heavenlyStems[monthStem] + earthlyBranches[monthBranch]

        // 干支日（基于儒略日 JDN 精确计算：2000-01-01 为戊午日，序号 54）
        let jdn = julianDayNumber(year: gYear, month: gMonth, day: gDay)
        let dayCycle = ((jdn - 2451545) + 54) % 60
        let normalizedDayCycle = (dayCycle + 60) % 60
        let ganzhiDay = heavenlyStems[normalizedDayCycle % 10] + earthlyBranches[normalizedDayCycle % 12]

        let baseMonthName = (1...12).contains(month) ? monthNames[month - 1] : "\(month)月"
        let monthName = isLeap ? "闰\(baseMonthName)" : baseMonthName
        let dayName = (1...30).contains(day) ? dayNames[day - 1] : "\(day)"

        return LunarInfo(
            lunarYear: lunarYear,
            cyclicYearIndex: cycleYear,
            month: month,
            isLeapMonth: isLeap,
            day: day,
            ganzhiYear: ganzhiYear,
            ganzhiMonth: ganzhiMonth,
            ganzhiDay: ganzhiDay,
            zodiac: zodiac,
            monthName: monthName,
            dayName: dayName
        )
    }

    /// 获取农历月份的“除夕”判断（判断明天是否为正月初一）
    public static func isChineseNewYearsEve(date: Date) -> Bool {
        let gregorian = makeGregorianCalendar()
        guard let tomorrow = gregorian.date(byAdding: .day, value: 1, to: date) else { return false }
        let nextLunar = lunarInfo(for: tomorrow)
        return nextLunar.month == 1 && !nextLunar.isLeapMonth && nextLunar.day == 1
    }

    /// 公历年月对应的主导干支年与生肖（取月中 15 日，避免月初跨年混淆）
    public static func monthYearHeader(year: Int, month: Int) -> (ganzhiYear: String, zodiac: String) {
        let gregorian = makeGregorianCalendar()
        let midDate = gregorian.date(from: DateComponents(year: year, month: month, day: 15, hour: 12)) ?? Date()
        let info = lunarInfo(for: midDate)
        return (info.ganzhiYear, info.zodiac)
    }

    /// 计算格里高利历儒略日数 (JDN)
    public static func julianDayNumber(year: Int, month: Int, day: Int) -> Int {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    /// 根据节气确定当前公历日期所处的干支月序号（0 = 寅月/立春后 ... 11 = 丑月/小寒后）
    private static func approximateSolarMonthIndex(year: Int, month: Int, day: Int) -> Int {
        let termStarts: [(termMonth: Int, termIndex: Int)] = [
            (2, 0),  // 立春 -> 寅月
            (3, 1),  // 惊蛰 -> 卯月
            (4, 2),  // 清明 -> 辰月
            (5, 3),  // 立夏 -> 巳月
            (6, 4),  // 芒种 -> 午月
            (7, 5),  // 小暑 -> 未月
            (8, 6),  // 立秋 -> 申月
            (9, 7),  // 白露 -> 酉月
            (10, 8), // 寒露 -> 戌月
            (11, 9), // 立冬 -> 亥月
            (12, 10),// 大雪 -> 子月
            (1, 11)  // 小寒 -> 丑月
        ]
        let yearTerms = SolarTermEngine.solarTerms(for: year)
        // Find the jie (month-starting term) day in this month
        let jieMap: [Int: (String, Int)] = [
            1: ("小寒", 11),
            2: ("立春", 0),
            3: ("惊蛰", 1),
            4: ("清明", 2),
            5: ("立夏", 3),
            6: ("芒种", 4),
            7: ("小暑", 5),
            8: ("立秋", 6),
            9: ("白露", 7),
            10: ("寒露", 8),
            11: ("立冬", 9),
            12: ("大雪", 10)
        ]
        _ = termStarts
        if let (jieName, idx) = jieMap[month],
           let termDay = yearTerms.first(where: { $0.month == month && $0.name == jieName })?.day {
            if day >= termDay {
                return idx
            } else {
                return (idx + 11) % 12
            }
        }
        return (month + 9) % 12
    }
}
