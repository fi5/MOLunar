import AppKit
import MOLunarCore
import SwiftUI

struct CalendarPopoverView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var eventManager: EventKitManager
    @ObservedObject var holidayUpdater: HolidayUpdater
    @ObservedObject var appUpdater: AppUpdater
    let onDismiss: () -> Void
    let onQuit: () -> Void

    @State private var displayYear: Int
    @State private var displayMonth: Int
    @State private var selectedDate: Date
    @State private var cachedGrid: MonthGrid
    @State private var showMonthYearPicker: Bool = false
    @State private var isPickingYear: Bool = false
    @State private var isShowingSettings: Bool = false
    @State private var pickerYear: Int
    @State private var yearPageStart: Int
    @State private var isHeaderHovered: Bool = false
    @State private var isPickerYearHovered: Bool = false
    @State private var keyMonitor: Any?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)
    private let monthColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    init(
        settings: AppSettings,
        eventManager: EventKitManager,
        holidayUpdater: HolidayUpdater,
        appUpdater: AppUpdater,
        onDismiss: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.settings = settings
        self.eventManager = eventManager
        self.holidayUpdater = holidayUpdater
        self.appUpdater = appUpdater
        self.onDismiss = onDismiss
        self.onQuit = onQuit

        let cal = CalendarEngine.gregorianCalendar()
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        let y = comps.year ?? 2026
        let m = comps.month ?? 12

        _displayYear = State(initialValue: y)
        _displayMonth = State(initialValue: m)
        _pickerYear = State(initialValue: y)
        _yearPageStart = State(initialValue: max(1900, min(2089, (y / 10) * 10)))
        _selectedDate = State(initialValue: now)
        _cachedGrid = State(initialValue: CalendarEngine.buildMonthGrid(
            year: y,
            month: m,
            weekStart: settings.weekStart,
            referenceToday: now
        ))
    }

    private var accentColor: Color {
        ThemePalette.accent(for: settings.accentTheme)
    }

    private var selectedDayItem: CalendarDayItem {
        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.year, .month, .day], from: selectedDate)
        let key = HolidayStore.dateKey(year: comps.year ?? displayYear, month: comps.month ?? displayMonth, day: comps.day ?? 1)
        if let found = cachedGrid.days.first(where: { $0.id == key }) {
            return found
        }
        return CalendarEngine.dayItem(for: selectedDate)
    }

    private var isViewingTodayMonth: Bool {
        let cal = CalendarEngine.gregorianCalendar()
        let now = cal.dateComponents([.year, .month], from: Date())
        return now.year == displayYear && now.month == displayMonth
    }

    var body: some View {
        ZStack {
            VisualEffectView(material: .popover, blendingMode: .behindWindow)
                .ignoresSafeArea()

            Color(nsColor: .windowBackgroundColor)
                .opacity(0.28)
                .ignoresSafeArea()

            if isShowingSettings {
                VStack(spacing: 4) {
                    settingsHeaderView
                        .padding(.horizontal, 14)
                        .padding(.top, 12)
                        .padding(.bottom, 2)
                    SettingsView(
                        settings: settings,
                        holidayUpdater: holidayUpdater,
                        appUpdater: appUpdater,
                        embedded: true
                    )
                }
                .padding(.bottom, 6)
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                VStack(spacing: 10) {
                    headerView

                    if showMonthYearPicker {
                        monthYearPickerView
                    } else {
                        weekdayRow
                        calendarGrid
                    }

                    DayDetailCard(
                        day: selectedDayItem,
                        accentColor: accentColor,
                        events: eventManager.events(on: selectedDayItem.id),
                        showEventsSection: settings.showSystemEvents,
                        isEventsAuthorized: eventManager.isAuthorized,
                        onOpenSystemCalendar: { openSystemCalendar(on: selectedDayItem.date) },
                        onRequestEventsAccess: {
                            Task {
                                await eventManager.requestAccessIfNeeded()
                                eventManager.loadEvents(forMonth: displayYear, month: displayMonth)
                            }
                        }
                    )
                }
                .padding(14)
                .transition(.opacity.combined(with: .move(edge: .leading)))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
                .allowsHitTesting(false)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .frame(width: 344)
        .focusEffectDisabled()
        .onAppear {
            goToToday()
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
        .onChange(of: settings.weekStart) { _, _ in
            rebuildGrid()
        }
        .onChange(of: holidayUpdater.dataVersion) { _, _ in
            rebuildGrid()
        }
        .onReceive(NotificationCenter.default.publisher(for: .molunarResetToToday)) { _ in
            goToToday()
        }
        .onReceive(NotificationCenter.default.publisher(for: .molunarOpenSettings)) { _ in
            withAnimation(.easeInOut(duration: 0.18)) {
                isShowingSettings = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .molunarShowCalendar)) { _ in
            withAnimation(.easeInOut(duration: 0.18)) {
                isShowingSettings = false
            }
        }
    }

    private var settingsHeaderView: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    isShowingSettings = false
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                    Text("日历")
                        .font(.system(size: 12.5, weight: .medium))
                }
                .foregroundStyle(Color.primary.opacity(0.82))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            }
            .buttonStyle(.plain)
            .help("返回日历 (Esc)")

            Spacer()

            Text("偏好设置")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(.primary)

            Spacer()

            Color.clear
                .frame(width: 52, height: 1)
        }
    }

    private var headerView: some View {
        HStack(alignment: .center, spacing: 8) {
            Button {
                pickerYear = displayYear
                yearPageStart = max(1900, min(2089, (displayYear / 10) * 10))
                isPickingYear = false
                showMonthYearPicker.toggle()
            } label: {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text("\(String(format: "%d", displayYear)) 年 \(displayMonth) 月")
                            .font(.system(size: 16.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.primary)

                        Image(systemName: showMonthYearPicker ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(Color.primary.opacity(0.62))
                    }

                    Text("\(cachedGrid.ganzhiYear)\(cachedGrid.zodiac)年")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.72))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(showMonthYearPicker || isHeaderHovered ? Color.primary.opacity(0.065) : Color.clear)
                )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHeaderHovered = hovering
            }
            .help("点击选择年份与月份")

            Spacer()

            HStack(spacing: 4) {
                navButton(symbol: "chevron.left", help: showMonthYearPicker ? (isPickingYear ? "上一组年份" : "上一年") : "上个月") {
                    if showMonthYearPicker {
                        if isPickingYear {
                            yearPageStart = max(1900, yearPageStart - 12)
                        } else {
                            pickerYear = max(1900, pickerYear - 1)
                        }
                    } else {
                        shiftMonth(by: -1)
                    }
                }

                Button(action: goToToday) {
                    Text("今")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isViewingTodayMonth && !showMonthYearPicker ? Color.primary.opacity(0.65) : accentColor)
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isViewingTodayMonth && !showMonthYearPicker ? Color.primary.opacity(0.05) : accentColor.opacity(0.14))
                        )
                }
                .buttonStyle(.plain)
                .help("回到今天 (T)")

                navButton(symbol: "chevron.right", help: showMonthYearPicker ? (isPickingYear ? "下一组年份" : "下一年") : "下个月") {
                    if showMonthYearPicker {
                        if isPickingYear {
                            yearPageStart = min(2089, yearPageStart + 12)
                        } else {
                            pickerYear = min(2100, pickerYear + 1)
                        }
                    } else {
                        shiftMonth(by: 1)
                    }
                }
            }

            Divider()
                .frame(height: 14)
                .padding(.horizontal, 1)

            Menu {
                if appUpdater.hasUpdate, let latest = appUpdater.latestVersion {
                    Button("发现新版本 \(latest)，前往下载…") {
                        appUpdater.openReleasePage()
                    }
                    Divider()
                }
                Button("偏好设置…") {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isShowingSettings = true
                    }
                }
                Button("打开系统日历") {
                    openSystemCalendar(on: selectedDayItem.date)
                }
                Divider()
                Button("退出 MOLunar", action: onQuit)
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )

                    if appUpdater.hasUpdate {
                        Circle()
                            .fill(accentColor)
                            .frame(width: 6, height: 6)
                            .offset(x: 1, y: -1)
                    }
                }
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
    }

    private var monthYearPickerView: some View {
        let nowComps = CalendarEngine.gregorianCalendar().dateComponents([.year, .month], from: Date())
        let todayYear = nowComps.year ?? 2026
        let todayMonth = nowComps.month ?? 12
        let yearEnd = min(2100, yearPageStart + 11)

        return VStack(spacing: 12) {
            HStack {
                Button {
                    if isPickingYear {
                        yearPageStart = max(1900, yearPageStart - 12)
                    } else {
                        pickerYear = max(1900, pickerYear - 1)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.72))
                        .frame(width: 26, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.primary.opacity(0.055))
                        )
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    if isPickingYear {
                        isPickingYear = false
                    } else {
                        yearPageStart = max(1900, min(2089, (pickerYear / 10) * 10))
                        isPickingYear = true
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isPickingYear ? "\(String(format: "%d", yearPageStart)) – \(String(format: "%d", yearEnd))" : "\(String(format: "%d", pickerYear)) 年")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)

                        Image(systemName: isPickingYear ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.primary.opacity(0.62))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isPickerYearHovered ? Color.primary.opacity(0.07) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isPickerYearHovered = hovering
                }
                .help(isPickingYear ? "返回月份选择" : "点击选择年份")

                Spacer()

                Button {
                    if isPickingYear {
                        yearPageStart = min(2089, yearPageStart + 12)
                    } else {
                        pickerYear = min(2100, pickerYear + 1)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.72))
                        .frame(width: 26, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.primary.opacity(0.055))
                        )
                }
                .buttonStyle(.plain)
            }

            if isPickingYear {
                LazyVGrid(columns: monthColumns, spacing: 8) {
                    ForEach(yearPageStart...yearEnd, id: \.self) { year in
                        let isSelectedYear = (year == displayYear)
                        let isTodayYear = (year == todayYear)

                        Button {
                            pickerYear = year
                            isPickingYear = false
                        } label: {
                            Text(String(format: "%d", year))
                                .font(.system(size: 13.5, weight: isSelectedYear || isTodayYear ? .semibold : .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(isSelectedYear ? .white : (isTodayYear ? accentColor : .primary))
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelectedYear ? accentColor : Color.primary.opacity(isTodayYear ? 0.08 : 0.045))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(isTodayYear && !isSelectedYear ? accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                LazyVGrid(columns: monthColumns, spacing: 8) {
                    ForEach(1...12, id: \.self) { month in
                        let isSelectedMonth = (pickerYear == displayYear && month == displayMonth)
                        let isTodayMonth = (pickerYear == todayYear && month == todayMonth)

                        Button {
                            displayYear = pickerYear
                            displayMonth = month
                            showMonthYearPicker = false
                            isPickingYear = false
                            rebuildGrid()
                        } label: {
                            Text("\(month)月")
                                .font(.system(size: 13.5, weight: isSelectedMonth || isTodayMonth ? .semibold : .medium, design: .rounded))
                                .foregroundStyle(isSelectedMonth ? .white : (isTodayMonth ? accentColor : .primary))
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelectedMonth ? accentColor : Color.primary.opacity(isTodayMonth ? 0.08 : 0.045))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(isTodayMonth && !isSelectedMonth ? accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .frame(height: 294, alignment: .center)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
    }

    private func navButton(symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.75))
                .frame(width: 22, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.055))
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var weekdayRow: some View {
        LazyVGrid(columns: columns, spacing: 3) {
            ForEach(Array(cachedGrid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                let isWeekendSymbol = (symbol == "六" || symbol == "日")
                Text(symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isWeekendSymbol ? ThemePalette.weekendTextColor.opacity(0.9) : Color.primary.opacity(0.72))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
            }
        }
    }

    private var calendarGrid: some View {
        LazyVGrid(columns: columns, spacing: 3) {
            ForEach(cachedGrid.days) { day in
                let isSelected = (day.id == selectedDayItem.id)
                let colors: [Color] = settings.showSystemEvents
                    ? eventManager.events(on: day.id).map(\.color)
                    : []

                DayCellView(
                    day: day,
                    isSelected: isSelected,
                    accentColor: accentColor,
                    showLunar: settings.showLunar,
                    showSolarTerms: settings.showSolarTerms,
                    showHolidayBadges: settings.showHolidayBadges,
                    eventColors: colors,
                    onSelect: {
                        selectedDate = day.date
                        if !day.isCurrentMonth {
                            withAnimation(.easeOut(duration: 0.20)) {
                                displayYear = day.year
                                displayMonth = day.month
                                rebuildGrid()
                            }
                        }
                    },
                    onDoubleClick: {
                        openSystemCalendar(on: day.date)
                    }
                )
            }
        }
    }

    private func rebuildGrid() {
        cachedGrid = CalendarEngine.buildMonthGrid(
            year: displayYear,
            month: displayMonth,
            weekStart: settings.weekStart
        )
        if settings.showSystemEvents {
            eventManager.loadEvents(forMonth: displayYear, month: displayMonth)
        }
    }

    private func shiftMonth(by delta: Int) {
        let next = CalendarEngine.shiftMonth(year: displayYear, month: displayMonth, delta: delta)
        withAnimation(.easeOut(duration: 0.20)) {
            displayYear = next.year
            displayMonth = next.month
            rebuildGrid()
        }
    }

    private func goToToday() {
        let cal = CalendarEngine.gregorianCalendar()
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        displayYear = comps.year ?? displayYear
        displayMonth = comps.month ?? displayMonth
        pickerYear = displayYear
        yearPageStart = max(1900, min(2089, (displayYear / 10) * 10))
        selectedDate = now
        showMonthYearPicker = false
        isPickingYear = false
        rebuildGrid()
    }

    private func moveSelectedDay(by delta: Int) {
        let cal = CalendarEngine.gregorianCalendar()
        guard let nextDate = cal.date(byAdding: .day, value: delta, to: selectedDate) else { return }
        let comps = cal.dateComponents([.year, .month], from: nextDate)
        selectedDate = nextDate
        if let y = comps.year, let m = comps.month, (y != displayYear || m != displayMonth) {
            withAnimation(.easeOut(duration: 0.18)) {
                displayYear = y
                displayMonth = m
                rebuildGrid()
            }
        }
    }

    private func openSystemCalendar(on date: Date) {
        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        if let y = comps.year, let m = comps.month, let d = comps.day {
            let source = """
            set targetDate to current date
            set day of targetDate to 1
            set year of targetDate to \(y)
            set month of targetDate to \(m)
            set day of targetDate to \(d)
            set time of targetDate to 43200
            tell application "Calendar"
                activate
                view calendar at targetDate
            end tell
            """
            if let appleScript = NSAppleScript(source: source) {
                var error: NSDictionary?
                appleScript.executeAndReturnError(&error)
            }
        }
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else {
                return event
            }
            if isShowingSettings {
                if event.keyCode == 53 { // Esc returns to calendar
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isShowingSettings = false
                    }
                    return nil
                }
                return event
            }
            if event.keyCode == 53 { // Esc steps back out of picker, or closes panel
                if showMonthYearPicker {
                    if isPickingYear {
                        isPickingYear = false
                    } else {
                        showMonthYearPicker = false
                    }
                } else {
                    onDismiss()
                }
                return nil
            }
            switch event.keyCode {
            case 123: // Left arrow
                if showMonthYearPicker {
                    if isPickingYear {
                        yearPageStart = max(1900, yearPageStart - 12)
                    } else {
                        pickerYear = max(1900, pickerYear - 1)
                    }
                } else {
                    moveSelectedDay(by: -1)
                }
                return nil
            case 124: // Right arrow
                if showMonthYearPicker {
                    if isPickingYear {
                        yearPageStart = min(2089, yearPageStart + 12)
                    } else {
                        pickerYear = min(2100, pickerYear + 1)
                    }
                } else {
                    moveSelectedDay(by: 1)
                }
                return nil
            case 125: // Down arrow
                if !showMonthYearPicker { moveSelectedDay(by: 7) }
                return nil
            case 126: // Up arrow
                if !showMonthYearPicker { moveSelectedDay(by: -7) }
                return nil
            case 49, 17: // Space or 'T'
                goToToday()
                return nil
            default:
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }
}
