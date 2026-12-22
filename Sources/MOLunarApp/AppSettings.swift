import Foundation
import MOLunarCore
import ServiceManagement
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let menuBarStyle = "menuBarStyle"
        static let menuBarShowIcon = "menuBarShowIcon"
        static let menuBarShowDate = "menuBarShowDate"
        static let menuBarDateFormat = "menuBarDateFormat"
        static let menuBarShowWeekday = "menuBarShowWeekday"
        static let menuBarWeekdayFormat = "menuBarWeekdayFormat"
        static let menuBarShowLunar = "menuBarShowLunar"
        static let menuBarShowFestival = "menuBarShowFestival"
        static let menuBarShowHolidayBadge = "menuBarShowHolidayBadge"
        static let weekStart = "weekStart"
        static let accentTheme = "accentTheme"
        static let showLunar = "showLunar"
        static let showSolarTerms = "showSolarTerms"
        static let showHolidayBadges = "showHolidayBadges"
        static let showSystemEvents = "showSystemEvents"
        static let autoUpdateHolidays = "autoUpdateHolidays"
        static let autoCheckAppUpdates = "autoCheckAppUpdates"
    }

    @Published var menuBarShowIcon: Bool {
        didSet {
            defaults.set(menuBarShowIcon, forKey: Keys.menuBarShowIcon)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarShowDate: Bool {
        didSet {
            defaults.set(menuBarShowDate, forKey: Keys.menuBarShowDate)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarDateFormat: MenuBarDateFormat {
        didSet {
            defaults.set(menuBarDateFormat.rawValue, forKey: Keys.menuBarDateFormat)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarShowWeekday: Bool {
        didSet {
            defaults.set(menuBarShowWeekday, forKey: Keys.menuBarShowWeekday)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarWeekdayFormat: MenuBarWeekdayFormat {
        didSet {
            defaults.set(menuBarWeekdayFormat.rawValue, forKey: Keys.menuBarWeekdayFormat)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarShowLunar: Bool {
        didSet {
            defaults.set(menuBarShowLunar, forKey: Keys.menuBarShowLunar)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarShowFestival: Bool {
        didSet {
            defaults.set(menuBarShowFestival, forKey: Keys.menuBarShowFestival)
            onMenuBarAppearanceChange?()
        }
    }

    @Published var menuBarShowHolidayBadge: Bool {
        didSet {
            defaults.set(menuBarShowHolidayBadge, forKey: Keys.menuBarShowHolidayBadge)
            onMenuBarAppearanceChange?()
        }
    }

    var menuBarDisplayOptions: MenuBarDisplayOptions {
        MenuBarDisplayOptions(
            showIcon: menuBarShowIcon,
            showDate: menuBarShowDate,
            dateFormat: menuBarDateFormat,
            showWeekday: menuBarShowWeekday,
            weekdayFormat: menuBarWeekdayFormat,
            showLunar: menuBarShowLunar,
            showFestival: menuBarShowFestival,
            showHolidayBadge: menuBarShowHolidayBadge
        )
    }

    @Published var weekStart: WeekStartDay {
        didSet { defaults.set(weekStart.rawValue, forKey: Keys.weekStart) }
    }

    @Published var accentTheme: AccentTheme {
        didSet { defaults.set(accentTheme.rawValue, forKey: Keys.accentTheme) }
    }

    @Published var showLunar: Bool {
        didSet { defaults.set(showLunar, forKey: Keys.showLunar) }
    }

    @Published var showSolarTerms: Bool {
        didSet { defaults.set(showSolarTerms, forKey: Keys.showSolarTerms) }
    }

    @Published var showHolidayBadges: Bool {
        didSet { defaults.set(showHolidayBadges, forKey: Keys.showHolidayBadges) }
    }

    @Published var showSystemEvents: Bool {
        didSet {
            defaults.set(showSystemEvents, forKey: Keys.showSystemEvents)
            onEventsSettingChange?(showSystemEvents)
        }
    }

    @Published var autoUpdateHolidays: Bool {
        didSet { defaults.set(autoUpdateHolidays, forKey: Keys.autoUpdateHolidays) }
    }

    @Published var autoCheckAppUpdates: Bool {
        didSet { defaults.set(autoCheckAppUpdates, forKey: Keys.autoCheckAppUpdates) }
    }

    @Published var launchAtLogin: Bool = false

    var onMenuBarAppearanceChange: (() -> Void)?
    var onEventsSettingChange: ((Bool) -> Void)?

    init() {
        let hasNewMenuBarKeys = defaults.object(forKey: Keys.menuBarShowIcon) != nil
        let legacyStyle = MenuBarDisplayStyle(rawValue: defaults.string(forKey: Keys.menuBarStyle) ?? "") ?? .iconAndDate

        let defaultShowIcon: Bool
        let defaultShowDate: Bool
        let defaultShowWeekday: Bool
        let defaultShowLunar: Bool
        if hasNewMenuBarKeys {
            defaultShowIcon = true
            defaultShowDate = true
            defaultShowWeekday = true
            defaultShowLunar = false
        } else {
            switch legacyStyle {
            case .iconOnly:
                defaultShowIcon = true
                defaultShowDate = false
                defaultShowWeekday = false
                defaultShowLunar = false
            case .iconAndDate:
                defaultShowIcon = true
                defaultShowDate = true
                defaultShowWeekday = true
                defaultShowLunar = false
            case .iconDateAndLunar:
                defaultShowIcon = true
                defaultShowDate = true
                defaultShowWeekday = false
                defaultShowLunar = true
            }
        }

        self.menuBarShowIcon = defaults.object(forKey: Keys.menuBarShowIcon) as? Bool ?? defaultShowIcon
        self.menuBarShowDate = defaults.object(forKey: Keys.menuBarShowDate) as? Bool ?? defaultShowDate
        let dateFormatRaw = defaults.string(forKey: Keys.menuBarDateFormat) ?? MenuBarDateFormat.chinese.rawValue
        self.menuBarDateFormat = MenuBarDateFormat(rawValue: dateFormatRaw) ?? .chinese
        self.menuBarShowWeekday = defaults.object(forKey: Keys.menuBarShowWeekday) as? Bool ?? defaultShowWeekday
        let weekdayFormatRaw = defaults.string(forKey: Keys.menuBarWeekdayFormat) ?? MenuBarWeekdayFormat.withPrefix.rawValue
        self.menuBarWeekdayFormat = MenuBarWeekdayFormat(rawValue: weekdayFormatRaw) ?? .withPrefix
        self.menuBarShowLunar = defaults.object(forKey: Keys.menuBarShowLunar) as? Bool ?? defaultShowLunar
        self.menuBarShowFestival = defaults.object(forKey: Keys.menuBarShowFestival) as? Bool ?? false
        self.menuBarShowHolidayBadge = defaults.object(forKey: Keys.menuBarShowHolidayBadge) as? Bool ?? false

        let weekRaw = defaults.object(forKey: Keys.weekStart) as? Int ?? WeekStartDay.monday.rawValue
        self.weekStart = WeekStartDay(rawValue: weekRaw) ?? .monday

        let themeRaw = defaults.string(forKey: Keys.accentTheme) ?? AccentTheme.jade.rawValue
        self.accentTheme = AccentTheme(rawValue: themeRaw) ?? .jade

        self.showLunar = defaults.object(forKey: Keys.showLunar) as? Bool ?? true
        self.showSolarTerms = defaults.object(forKey: Keys.showSolarTerms) as? Bool ?? true
        self.showHolidayBadges = defaults.object(forKey: Keys.showHolidayBadges) as? Bool ?? true
        self.showSystemEvents = defaults.object(forKey: Keys.showSystemEvents) as? Bool ?? false
        self.autoUpdateHolidays = defaults.object(forKey: Keys.autoUpdateHolidays) as? Bool ?? true
        self.autoCheckAppUpdates = defaults.object(forKey: Keys.autoCheckAppUpdates) as? Bool ?? true

        self.launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }
}
