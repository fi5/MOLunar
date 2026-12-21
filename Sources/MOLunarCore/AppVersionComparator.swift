import Foundation

/// 语义化版本号比较工具（用于检查 GitHub Release 新版本）
public enum AppVersionComparator {
    /// 判断 `latest` 是否严格高于 `current`（支持可选 "v" 前缀，如 "v1.0.2" vs "1.0.0"）
    public static func isNewer(latest: String, than current: String) -> Bool {
        let l = parse(latest)
        let c = parse(current)
        let maxCount = max(l.count, c.count)
        for i in 0..<maxCount {
            let lv = i < l.count ? l[i] : 0
            let cv = i < c.count ? c[i] : 0
            if lv != cv {
                return lv > cv
            }
        }
        return false
    }

    private static func parse(_ version: String) -> [Int] {
        let cleaned = version
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "v", with: "", options: .anchored)
        return cleaned
            .split(separator: "-")
            .first?
            .split(separator: ".")
            .compactMap { Int($0) } ?? [0]
    }
}
