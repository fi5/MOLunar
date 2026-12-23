import MOLunarCore
import SwiftUI

enum ThemePalette {
    static func accent(for theme: AccentTheme) -> Color {
        switch theme {
        case .jade:
            return Color(red: 0.14, green: 0.56, blue: 0.50) // 温润青玉
        case .indigo:
            return Color(red: 0.30, green: 0.38, blue: 0.78) // 沉稳靛蓝
        case .crimson:
            return Color(red: 0.78, green: 0.25, blue: 0.28) // 低饱和绯红
        case .amber:
            return Color(red: 0.80, green: 0.49, blue: 0.16) // 暖调琥珀
        case .system:
            return Color.accentColor
        }
    }

    /// 休假徽章背景（柔和薄荷绿）
    static let restBadgeBackground = Color(red: 0.16, green: 0.62, blue: 0.45).opacity(0.20)
    static let restBadgeForeground = Color(red: 0.08, green: 0.46, blue: 0.31)

    /// 调休补班徽章背景（柔和琥珀橙）
    static let workBadgeBackground = Color(red: 0.86, green: 0.46, blue: 0.15).opacity(0.20)
    static let workBadgeForeground = Color(red: 0.68, green: 0.31, blue: 0.06)

    /// 节气强调色（沉稳靛青，提升毛玻璃背景下的可读性）
    static let solarTermColor = Color(red: 0.10, green: 0.36, blue: 0.58)

    /// 节日强调色（低饱和朱砂）
    static let festivalColor = Color(red: 0.78, green: 0.27, blue: 0.25)

    /// 周末文字柔和色
    static let weekendTextColor = Color(red: 0.74, green: 0.30, blue: 0.28)
}
