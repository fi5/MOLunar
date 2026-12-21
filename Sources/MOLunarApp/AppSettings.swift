import Foundation
import MOLunarCore
import ServiceManagement
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let menuBarStyle = "menuBarStyle"
        static let weekStart = "weekStart"
        static let accentTheme = "accentTheme"
        static let showLunar = "showLunar"
        static let showSolarTerms = "showSolarTerms"
        static let showHolidayBadges = "showHolidayBadges"
        static let showSystemEvents = "showSystemEvents"
        static let autoUpdateHolidays = "autoUpdateHolidays"
        static let autoCheckAppUpdates = "autoCheckAppUpdates"
    }

    @Published var menuBarStyle: MenuBarDisplayStyle {
        didSet {
            defaults.set(menuBarStyle.rawValue, forKey: Keys.menuBarStyle)
            onMenuBarAppearanceChange?()
        }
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
        let styleRaw = defaults.string(forKey: Keys.menuBarStyle) ?? MenuBarDisplayStyle.iconAndDate.rawValue
        self.menuBarStyle = MenuBarDisplayStyle(rawValue: styleRaw) ?? .iconAndDate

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
