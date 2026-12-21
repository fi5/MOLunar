import Foundation

public struct SolarTermEntry: Sendable, Hashable {
    public let year: Int
    public let month: Int
    public let day: Int
    public let name: String
}

/// 离线二十四节气计算引擎（基于寿星天文历 C 值近似算法，覆盖 1900-2100 年）
public enum SolarTermEngine {
    private static let cacheLock = NSLock()
    private nonisolated(unsafe) static var termsCache: [Int: [SolarTermEntry]] = [:]
    private nonisolated(unsafe) static var termsByMonthDayCache: [Int: [Int: String]] = [:]

    public static let termNames: [String] = [
        "小寒", "大寒", "立春", "雨水", "惊蛰", "春分",
        "清明", "谷雨", "立夏", "小满", "芒种", "夏至",
        "小暑", "大暑", "立秋", "处暑", "白露", "秋分",
        "寒露", "霜降", "立冬", "小雪", "大雪", "冬至"
    ]

    // 20世纪 (1900-1999) C 值
    private static let cValues20: [Double] = [
        6.11, 20.84, 4.6295, 19.4599, 6.3826, 21.4155,
        5.59, 20.888, 6.318, 21.86, 6.5, 22.20,
        7.928, 23.65, 8.35, 23.95, 8.44, 23.822,
        9.098, 24.218, 8.218, 23.08, 7.9, 22.60
    ]

    // 21世纪 (2000-2099) C 值
    private static let cValues21: [Double] = [
        5.4055, 20.12, 3.87, 18.73, 5.63, 20.646,
        4.81, 20.1, 5.52, 21.04, 5.678, 21.37,
        7.108, 22.83, 7.5, 23.13, 7.646, 23.042,
        8.318, 23.438, 7.438, 22.36, 7.18, 21.94
    ]

    /// 计算指定公历年的全部 24 节气日期（带内存缓存，重复查询 O(1)）
    public static func solarTerms(for year: Int) -> [SolarTermEntry] {
        guard (1900...2100).contains(year) else { return [] }

        cacheLock.lock()
        if let cached = termsCache[year] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()

        let y = Double(year % 100)
        let d = 0.2422
        let is21stCentury = year >= 2000
        let cArray = is21stCentury ? cValues21 : cValues20

        let entries: [SolarTermEntry] = (0..<24).map { idx in
            let month = (idx / 2) + 1
            let lOffset: Int
            // 小寒、大寒、立春、雨水 在闰年偏移计算上减 1
            if idx <= 3 {
                lOffset = Int(floor((y - 1.0) / 4.0))
            } else {
                lOffset = Int(floor(y / 4.0))
            }
            var day = Int(floor(y * d + cArray[idx])) - lOffset
            day += adjustment(year: year, termIndex: idx)
            return SolarTermEntry(year: year, month: month, day: day, name: termNames[idx])
        }

        var lookup: [Int: String] = [:]
        lookup.reserveCapacity(24)
        for entry in entries {
            lookup[entry.month * 100 + entry.day] = entry.name
        }

        cacheLock.lock()
        termsCache[year] = entries
        termsByMonthDayCache[year] = lookup
        cacheLock.unlock()

        return entries
    }

    /// 获取某公历日期对应的节气名称（O(1) 缓存查找）
    public static func solarTerm(year: Int, month: Int, day: Int) -> String? {
        guard (1900...2100).contains(year) else { return nil }
        cacheLock.lock()
        if let lookup = termsByMonthDayCache[year] {
            cacheLock.unlock()
            return lookup[month * 100 + day]
        }
        cacheLock.unlock()
        _ = solarTerms(for: year)
        cacheLock.lock()
        let result = termsByMonthDayCache[year]?[month * 100 + day]
        cacheLock.unlock()
        return result
    }

    /// 极少数年份的精确天文偏移修正表
    private static func adjustment(year: Int, termIndex: Int) -> Int {
        switch (year, termIndex) {
        case (2019, 0): return -1 // 小寒
        case (2000, 1): return 1  // 大寒
        case (2026, 3): return -1 // 雨水: 2026-02-18
        case (2008, 9): return 1  // 小满
        case (2002, 14): return 1 // 立秋
        case (2016, 12): return 1 // 小暑
        case (2021, 23): return -1 // 冬至: 2021-12-21
        case (2024, 10): return -1 // 芒种: 2024-06-05
        default: return 0
        }
    }
}
