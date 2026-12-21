import MOLunarCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var holidayUpdater: HolidayUpdater
    @State private var manualYearText: String = {
        let year = CalendarEngine.gregorianCalendar().component(.year, from: Date())
        return "\(year + 1)"
    }()

    var body: some View {
        Form {
            Section("菜单栏显示") {
                Picker("显示样式", selection: $settings.menuBarStyle) {
                    ForEach(MenuBarDisplayStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }

                Toggle("开机自动启动", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                ))
            }

            Section("外观与布局") {
                Picker("每周起始日", selection: $settings.weekStart) {
                    ForEach(WeekStartDay.allCases) { start in
                        Text(start.title).tag(start)
                    }
                }

                Picker("主题强调色", selection: $settings.accentTheme) {
                    ForEach(AccentTheme.allCases) { theme in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(ThemePalette.accent(for: theme))
                                .frame(width: 9, height: 9)
                            Text(theme.title)
                        }
                        .tag(theme)
                    }
                }
            }

            Section("日历内容") {
                Toggle("显示农历日期", isOn: $settings.showLunar)
                Toggle("显示二十四节气", isOn: $settings.showSolarTerms)
                Toggle("显示法定休/班角标", isOn: $settings.showHolidayBadges)
                Toggle("显示系统日历日程（EventKit）", isOn: $settings.showSystemEvents)
            }

            Section("节假日在线更新") {
                Toggle("年底（11–12月）自动更新下一年", isOn: $settings.autoUpdateHolidays)

                HStack {
                    Text("已加载年份：\(holidayUpdater.loadedYearsText)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("上次：\(holidayUpdater.lastUpdatedDisplayText)")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }

                HStack(spacing: 8) {
                    TextField("年份", text: $manualYearText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 72)

                    Button("更新该年") {
                        guard let year = Int(manualYearText.trimmingCharacters(in: .whitespaces)),
                              (2007...2100).contains(year) else {
                            holidayUpdater.statusMessage = "请输入有效年份（2007–2100）"
                            return
                        }
                        Task { await holidayUpdater.manualUpdate(years: [year]) }
                    }
                    .disabled(holidayUpdater.isUpdating)

                    Spacer()

                    Button("更新今年与明年") {
                        Task { await holidayUpdater.manualUpdate() }
                    }
                    .disabled(holidayUpdater.isUpdating)
                }

                if holidayUpdater.isUpdating || !holidayUpdater.statusMessage.isEmpty {
                    HStack(spacing: 6) {
                        if holidayUpdater.isUpdating {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(holidayUpdater.statusMessage)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }

            Section("快捷键提示") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("方向键 ↑ ↓ ← → ：移动选中日期")
                    Text("T 或 空格键 ：快速回到今天")
                    Text("双击任意日期 ：在系统「日历」中打开")
                    Text("右键菜单栏图标 ：快捷菜单与退出")
                }
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 540)
    }
}
