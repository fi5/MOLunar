import Foundation

public enum HolidayStatus: String, Sendable, Hashable {
    case rest // 法定休假（休）
    case work // 调休补班（班）
}

public struct HolidayRecord: Sendable, Hashable {
    public let name: String
    public let status: HolidayStatus
}

/// 中国法定节假日与调休数据 + 常见公历/传统节日
public enum HolidayStore {
    /// 键格式："YYYY-MM-DD"
    /// 数据来源：国务院办公厅放假安排（2025、2026），后续可扩展新年度 JSON 或配置
    public static let statutorySchedule: [String: HolidayRecord] = {
        var map: [String: HolidayRecord] = [:]
        func addRest(_ name: String, _ dates: [String]) {
            for d in dates { map[d] = HolidayRecord(name: name, status: .rest) }
        }
        func addWork(_ name: String, _ dates: [String]) {
            for d in dates { map[d] = HolidayRecord(name: name, status: .work) }
        }

        // MARK: - 2025 年法定节假日与调休
        addRest("元旦", ["2025-01-01"])
        addRest("春节", [
            "2025-01-28", "2025-01-29", "2025-01-30", "2025-01-31",
            "2025-02-01", "2025-02-02", "2025-02-03", "2025-02-04"
        ])
        addWork("春节调休", ["2025-01-26", "2025-02-08"])
        addRest("清明节", ["2025-04-04", "2025-04-05", "2025-04-06"])
        addRest("劳动节", ["2025-05-01", "2025-05-02", "2025-05-03", "2025-05-04", "2025-05-05"])
        addWork("劳动节调休", ["2025-04-27"])
        addRest("端午节", ["2025-05-31", "2025-06-01", "2025-06-02"])
        addRest("国庆节", [
            "2025-10-01", "2025-10-02", "2025-10-03", "2025-10-04",
            "2025-10-05", "2025-10-06", "2025-10-07", "2025-10-08"
        ])
        addWork("国庆调休", ["2025-09-28", "2025-10-11"])

        // MARK: - 2026 年法定节假日与调休
        addRest("元旦", ["2026-01-01", "2026-01-02", "2026-01-03"])
        addWork("元旦调休", ["2026-01-04"])
        addRest("春节", [
            "2026-02-15", "2026-02-16", "2026-02-17", "2026-02-18",
            "2026-02-19", "2026-02-20", "2026-02-21", "2026-02-22", "2026-02-23"
        ])
        addWork("春节调休", ["2026-02-14", "2026-02-28"])
        addRest("清明节", ["2026-04-04", "2026-04-05", "2026-04-06"])
        addRest("劳动节", ["2026-05-01", "2026-05-02", "2026-05-03", "2026-05-04", "2026-05-05"])
        addWork("劳动节调休", ["2026-05-09"])
        addRest("端午节", ["2026-06-19", "2026-06-20", "2026-06-21"])
        addRest("中秋节", ["2026-09-25", "2026-09-26", "2026-09-27"])
        addRest("国庆节", [
            "2026-10-01", "2026-10-02", "2026-10-03", "2026-10-04",
            "2026-10-05", "2026-10-06", "2026-10-07"
        ])
        addWork("国庆调休", ["2026-09-20", "2026-10-10"])

        // MARK: - 2027 年法定节假日与调休（国务院办公厅通知）
        addRest("元旦", ["2027-01-01", "2027-01-02", "2027-01-03"])
        addRest("春节", [
            "2027-02-05", "2027-02-06", "2027-02-07", "2027-02-08",
            "2027-02-09", "2027-02-10", "2027-02-11", "2027-02-12", "2027-02-13"
        ])
        addWork("春节调休", ["2027-01-31", "2027-02-14"])
        addRest("清明节", ["2027-04-03", "2027-04-04", "2027-04-05"])
        addRest("劳动节", ["2027-05-01", "2027-05-02", "2027-05-03", "2027-05-04", "2027-05-05"])
        addWork("劳动节调休", ["2027-05-08"])
        addRest("端午节", ["2027-06-09"])
        addRest("中秋节", ["2027-09-15"])
        addRest("国庆节", [
            "2027-10-01", "2027-10-02", "2027-10-03", "2027-10-04",
            "2027-10-05", "2027-10-06", "2027-10-07"
        ])
        addWork("国庆调休", ["2027-09-26", "2027-10-09"])

        return map
    }()

    public static let gregorianFestivals: [String: String] = [
        "01-01": "元旦",
        "02-14": "情人节",
        "03-08": "妇女节",
        "03-12": "植树节",
        "04-01": "愚人节",
        "05-01": "劳动节",
        "05-04": "青年节",
        "06-01": "儿童节",
        "07-01": "建党节",
        "08-01": "建军节",
        "09-10": "教师节",
        "10-01": "国庆节",
        "10-31": "万圣夜",
        "12-24": "平安夜",
        "12-25": "圣诞节"
    ]

    public static let lunarFestivals: [String: String] = [
        "1-1": "春节",
        "1-15": "元宵",
        "2-2": "龙抬头",
        "5-5": "端午",
        "7-7": "七夕",
        "7-15": "中元",
        "8-15": "中秋",
        "9-9": "重阳",
        "12-8": "腊八",
        "12-23": "小年"
    ]

    public static func dateKey(year: Int, month: Int, day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func statutoryHoliday(year: Int, month: Int, day: Int) -> HolidayRecord? {
        statutorySchedule[dateKey(year: year, month: month, day: day)]
    }

    public static func gregorianFestival(month: Int, day: Int) -> String? {
        gregorianFestivals[String(format: "%02d-%02d", month, day)]
    }

    public static func lunarFestival(lunar: LunarInfo, isNewYearsEve: Bool) -> String? {
        if isNewYearsEve {
            return "除夕"
        }
        guard !lunar.isLeapMonth else { return nil }
        return lunarFestivals["\(lunar.month)-\(lunar.day)"]
    }
}
