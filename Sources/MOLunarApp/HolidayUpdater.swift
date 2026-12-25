import Foundation
import MOLunarCore
import SwiftUI

/// 在线节假日更新器
/// - 自动更新策略：仅在每年年底（11–12 月）静默检查并拉取下一年（currentYear + 1）的数据
/// - 手动更新策略：支持在设置中一键更新今年与下一年，或手动更新指定年份
@MainActor
final class HolidayUpdater: ObservableObject {
    @Published var isUpdating: Bool = false
    @Published var statusMessage: String = ""
    @Published var lastUpdatedAt: Date?
    @Published var dataVersion: Int = 0
    @Published var loadedYearsText: String = ""

    private let defaults = UserDefaults.standard
    private let cacheDirectory: URL

    private enum Keys {
        static let lastUpdatedAt = "holidayLastUpdatedAt"
        static let lastAutoCheckAt = "holidayLastAutoCheckAt"
        static let cachedYears = "holidayCachedYears"
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        self.cacheDirectory = appSupport.appendingPathComponent("MOLunar/holidays", isDirectory: true)
        self.lastUpdatedAt = defaults.object(forKey: Keys.lastUpdatedAt) as? Date

        loadCachedFiles()
        refreshLoadedYearsText()
    }

    /// 年底（11–12 月）自动检查并更新下一年的节假日；若下一年已成功缓存则跳过
    func autoUpdateNextYearIfNeeded(enabled: Bool, now: Date = Date()) async {
        guard enabled, !BuildFlavor.isOffline else { return }

        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.year, .month], from: now)
        guard let currentYear = comps.year, let currentMonth = comps.month else { return }

        // 仅在年底（11 月、12 月）触发自动更新
        guard currentMonth >= 11 else { return }

        let nextYear = currentYear + 1
        let cachedSet = Set(defaults.array(forKey: Keys.cachedYears) as? [Int] ?? [])
        guard !cachedSet.contains(nextYear) else { return }

        // 24 小时内最多自动尝试一次，避免重复联网
        if let lastCheck = defaults.object(forKey: Keys.lastAutoCheckAt) as? Date,
           now.timeIntervalSince(lastCheck) < 24 * 3600 {
            return
        }
        defaults.set(now, forKey: Keys.lastAutoCheckAt)

        _ = await fetchAndApply(years: [nextYear], silent: true)
    }

    /// 手动更新指定年份（默认今年与下一年）
    func manualUpdate(years: [Int]? = nil) async {
        let targetYears: [Int]
        if let years, !years.isEmpty {
            targetYears = years
        } else {
            let currentYear = CalendarEngine.gregorianCalendar().component(.year, from: Date())
            targetYears = [currentYear, currentYear + 1]
        }
        _ = await fetchAndApply(years: targetYears, silent: false)
    }

    var lastUpdatedDisplayText: String {
        guard let date = lastUpdatedAt else { return "尚未在线更新" }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }

    private func fetchAndApply(years: [Int], silent: Bool) async -> Bool {
        guard !BuildFlavor.isOffline, !isUpdating else { return false }
        isUpdating = true
        if !silent {
            statusMessage = "正在更新 \(years.map(String.init).joined(separator: "、")) 年…"
        }
        defer { isUpdating = false }

        var succeededYears: [Int] = []
        var lastError: String?

        for year in years {
            do {
                let data = try await downloadYearJSON(year: year)
                let records = try HolidayStore.parseAndValidate(data: data, expectedYear: year)
                try saveCache(data: data, year: year)
                HolidayStore.applyOverride(year: year, records: records)
                succeededYears.append(year)
            } catch {
                lastError = "\(year) 年更新失败：\(error.localizedDescription)"
            }
        }

        if !succeededYears.isEmpty {
            var cachedSet = Set(defaults.array(forKey: Keys.cachedYears) as? [Int] ?? [])
            cachedSet.formUnion(succeededYears)
            defaults.set(Array(cachedSet).sorted(), forKey: Keys.cachedYears)

            let now = Date()
            lastUpdatedAt = now
            defaults.set(now, forKey: Keys.lastUpdatedAt)
            dataVersion += 1
            refreshLoadedYearsText()

            if !silent {
                let yearsLabel = succeededYears.map(String.init).joined(separator: "、")
                if let lastError {
                    statusMessage = "已更新 \(yearsLabel) 年；\(lastError)"
                } else {
                    statusMessage = "已更新 \(yearsLabel) 年法定节假日"
                }
            }
            return true
        } else {
            if !silent {
                statusMessage = lastError ?? "更新失败，已保留本地数据"
            }
            return false
        }
    }

    private func downloadYearJSON(year: Int) async throws -> Data {
        let urls: [String] = [
            "https://cdn.jsdelivr.net/gh/NateScarlet/holiday-cn@master/\(year).json",
            "https://fastly.jsdelivr.net/gh/NateScarlet/holiday-cn@master/\(year).json",
            "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/\(year).json"
        ]

        var lastError: Error = URLError(.cannotLoadFromNetwork)
        for urlString in urls {
            guard let url = URL(string: urlString) else { continue }
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
            request.setValue("MOLunar/1.0", forHTTPHeaderField: "User-Agent")
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), !data.isEmpty {
                    return data
                }
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func saveCache(data: Data, year: Int) throws {
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        let fileURL = cacheDirectory.appendingPathComponent("\(year).json")
        try data.write(to: fileURL, options: .atomic)
    }

    private func loadCachedFiles() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil) else {
            return
        }
        for url in files where url.pathExtension == "json" {
            let name = url.deletingPathExtension().lastPathComponent
            guard let year = Int(name),
                  let data = try? Data(contentsOf: url),
                  let records = try? HolidayStore.parseAndValidate(data: data, expectedYear: year) else {
                continue
            }
            HolidayStore.applyOverride(year: year, records: records)
        }
    }

    private func refreshLoadedYearsText() {
        let years = HolidayStore.loadedYears()
        guard let first = years.first, let last = years.last else {
            loadedYearsText = "无"
            return
        }
        loadedYearsText = first == last ? "\(first)" : "\(first)–\(last)"
    }
}
