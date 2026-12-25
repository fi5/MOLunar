import MOLunarCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var holidayUpdater: HolidayUpdater
    @ObservedObject var appUpdater: AppUpdater
    var embedded: Bool = false

    private let selectableYears: [Int] = {
        let currentYear = CalendarEngine.gregorianCalendar().component(.year, from: Date())
        return Array(2020...(currentYear + 2))
    }()

    @State private var selectedManualYear: Int = {
        let year = CalendarEngine.gregorianCalendar().component(.year, from: Date())
        return year + 1
    }()

    var body: some View {
        if embedded {
            formContent
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.hidden)
                .background(ScrollerHider())
                .frame(height: 444)
        } else {
            formContent
                .formStyle(.grouped)
                .frame(width: 416, height: 610)
        }
    }

    private var formContent: some View {
        Form {
            Section("菜单栏显示") {
                Toggle("显示日历图标", isOn: $settings.menuBarShowIcon)
                Toggle("显示日期", isOn: $settings.menuBarShowDate)

                if settings.menuBarShowDate {
                    Picker("日期格式", selection: $settings.menuBarDateFormat) {
                        ForEach(MenuBarDateFormat.allCases) { format in
                            Text(format.title).tag(format)
                        }
                    }
                }

                Toggle("显示星期", isOn: $settings.menuBarShowWeekday)

                if settings.menuBarShowWeekday {
                    Picker("星期格式", selection: $settings.menuBarWeekdayFormat) {
                        ForEach(MenuBarWeekdayFormat.allCases) { format in
                            Text(format.title).tag(format)
                        }
                    }
                }

                Toggle("显示农历", isOn: $settings.menuBarShowLunar)
                Toggle("显示节日 / 节气（仅当日）", isOn: $settings.menuBarShowFestival)
                Toggle("显示休 / 班标记（仅当日）", isOn: $settings.menuBarShowHolidayBadge)

                let preview = MenuBarDisplayOptions.formatTitle(for: Date(), options: settings.menuBarDisplayOptions)
                HStack(spacing: 6) {
                    Text("预览")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                    HStack(spacing: 4) {
                        if settings.menuBarDisplayOptions.effectiveShowIcon {
                            Image(systemName: "calendar")
                                .font(.system(size: 11.5))
                        }
                        if !preview.isEmpty {
                            Text(preview)
                                .font(.system(size: 12.5).monospacedDigit())
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.08)))
                }

                Text("提示：取消全部显示项时会自动保留图标。按住 ⌘ 键可将本项拖到系统时间紧左侧，重启后自动记住位置。")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)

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

            if !BuildFlavor.isOffline {
                Section("节假日在线更新") {
                    Toggle("年底（11–12月）自动更新下一年", isOn: $settings.autoUpdateHolidays)

                    HStack {
                        Text("已加载：\(holidayUpdater.loadedYearsText)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("上次：\(holidayUpdater.lastUpdatedDisplayText)")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }

                    HStack(spacing: 6) {
                        Picker("年份", selection: $selectedManualYear) {
                            ForEach(selectableYears, id: \.self) { year in
                                Text("\(String(format: "%d", year))年").tag(year)
                            }
                        }
                        .labelsHidden()
                        .frame(width: embedded ? 76 : 92)

                        Button("更新该年") {
                            Task { await holidayUpdater.manualUpdate(years: [selectedManualYear]) }
                        }
                        .controlSize(embedded ? .small : .regular)
                        .disabled(holidayUpdater.isUpdating)

                        Spacer(minLength: 4)

                        Button("更新今明两年") {
                            Task { await holidayUpdater.manualUpdate() }
                        }
                        .controlSize(embedded ? .small : .regular)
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

                Section("软件更新") {
                    Toggle("自动检查新版本（GitHub）", isOn: $settings.autoCheckAppUpdates)

                    HStack(spacing: 8) {
                        Text("当前版本：v\(appUpdater.currentVersion)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)

                        Spacer()

                        if appUpdater.hasUpdate {
                            Button("前往下载") {
                                appUpdater.openReleasePage()
                            }
                            .controlSize(.small)
                        }

                        Button("检查更新") {
                            Task { await appUpdater.checkForUpdates(silent: false) }
                        }
                        .disabled(appUpdater.isChecking)
                    }

                    if appUpdater.isChecking || !appUpdater.statusMessage.isEmpty {
                        HStack(spacing: 6) {
                            if appUpdater.isChecking {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(appUpdater.statusMessage)
                                .font(.system(size: 11))
                                .foregroundStyle(appUpdater.hasUpdate ? ThemePalette.accent(for: settings.accentTheme) : .secondary)
                                .lineLimit(2)
                        }
                    }
                }
            }

            Section("快捷键提示") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("点击年月标题 ：快速选择年份与月份")
                    Text("方向键 ↑ ↓ ← → ：移动选中日期")
                    Text("T 或 空格键 ：快速回到今天")
                    Text("双击任意日期 ：在系统「日历」中打开")
                    Text("右键菜单栏图标 ：快捷菜单与退出")
                }
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ScrollerHider: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            hideScrollers(startingFrom: view)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            hideScrollers(startingFrom: nsView)
        }
    }

    private func hideScrollers(startingFrom view: NSView) {
        var root: NSView? = view
        while let parent = root?.superview {
            if let scrollView = parent as? NSScrollView {
                scrollView.hasVerticalScroller = false
                scrollView.hasHorizontalScroller = false
                return
            }
            root = parent
        }
        guard let searchRoot = view.window?.contentView ?? root else { return }
        for scrollView in findScrollViews(in: searchRoot) {
            scrollView.hasVerticalScroller = false
            scrollView.hasHorizontalScroller = false
        }
    }

    private func findScrollViews(in view: NSView) -> [NSScrollView] {
        var result: [NSScrollView] = []
        if let scrollView = view as? NSScrollView {
            result.append(scrollView)
        }
        for subview in view.subviews {
            result.append(contentsOf: findScrollViews(in: subview))
        }
        return result
    }
}
