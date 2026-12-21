import AppKit
import MOLunarCore
import SwiftUI

struct CalendarPopoverView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var eventManager: EventKitManager
    @ObservedObject var holidayUpdater: HolidayUpdater
    let onOpenSettings: () -> Void
    let onQuit: () -> Void

    @State private var displayYear: Int
    @State private var displayMonth: Int
    @State private var selectedDate: Date
    @State private var keyMonitor: Any?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)

    init(
        settings: AppSettings,
        eventManager: EventKitManager,
        holidayUpdater: HolidayUpdater,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.settings = settings
        self.eventManager = eventManager
        self.holidayUpdater = holidayUpdater
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit

        let cal = CalendarEngine.gregorianCalendar()
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        _displayYear = State(initialValue: comps.year ?? 2026)
        _displayMonth = State(initialValue: comps.month ?? 12)
        _selectedDate = State(initialValue: now)
    }

    private var accentColor: Color {
        ThemePalette.accent(for: settings.accentTheme)
    }

    private var monthGrid: MonthGrid {
        _ = holidayUpdater.dataVersion
        return CalendarEngine.buildMonthGrid(
            year: displayYear,
            month: displayMonth,
            weekStart: settings.weekStart
        )
    }

    private var selectedDayItem: CalendarDayItem {
        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.year, .month, .day], from: selectedDate)
        let key = HolidayStore.dateKey(year: comps.year ?? displayYear, month: comps.month ?? displayMonth, day: comps.day ?? 1)
        if let found = monthGrid.days.first(where: { $0.id == key }) {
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

            VStack(spacing: 10) {
                headerView
                weekdayRow
                calendarGrid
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
        }
        .frame(width: 344)
        .onAppear {
            if settings.showSystemEvents {
                eventManager.loadEvents(forMonth: displayYear, month: displayMonth)
            }
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
        .onChange(of: displayYear) { _, _ in
            if settings.showSystemEvents {
                eventManager.loadEvents(forMonth: displayYear, month: displayMonth)
            }
        }
        .onChange(of: displayMonth) { _, _ in
            if settings.showSystemEvents {
                eventManager.loadEvents(forMonth: displayYear, month: displayMonth)
            }
        }
    }

    private var headerView: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(String(format: "%d", displayYear)) 年 \(displayMonth) 月")
                    .font(.system(size: 16.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)

                Text("\(monthGrid.ganzhiYear)\(monthGrid.zodiac)年")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.72))
            }

            Spacer()

            HStack(spacing: 4) {
                navButton(symbol: "chevron.left", help: "上个月") {
                    shiftMonth(by: -1)
                }

                Button(action: goToToday) {
                    Text("今")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isViewingTodayMonth ? .secondary : accentColor)
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isViewingTodayMonth ? Color.primary.opacity(0.05) : accentColor.opacity(0.14))
                        )
                }
                .buttonStyle(.plain)
                .help("回到今天 (T)")

                navButton(symbol: "chevron.right", help: "下个月") {
                    shiftMonth(by: 1)
                }
            }

            Divider()
                .frame(height: 14)
                .padding(.horizontal, 1)

            Menu {
                Button("偏好设置…", action: onOpenSettings)
                Button("打开系统日历") {
                    openSystemCalendar(on: selectedDayItem.date)
                }
                Divider()
                Button("退出 MOLunar", action: onQuit)
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 22)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.04))
                    )
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
    }

    private func navButton(symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var weekdayRow: some View {
        LazyVGrid(columns: columns, spacing: 3) {
            ForEach(Array(monthGrid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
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
            ForEach(monthGrid.days) { day in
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
                        withAnimation(.easeOut(duration: 0.14)) {
                            selectedDate = day.date
                            if !day.isCurrentMonth {
                                displayYear = day.year
                                displayMonth = day.month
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

    private func shiftMonth(by delta: Int) {
        withAnimation(.easeOut(duration: 0.16)) {
            let next = CalendarEngine.shiftMonth(year: displayYear, month: displayMonth, delta: delta)
            displayYear = next.year
            displayMonth = next.month
        }
    }

    private func goToToday() {
        let cal = CalendarEngine.gregorianCalendar()
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        withAnimation(.easeOut(duration: 0.16)) {
            displayYear = comps.year ?? displayYear
            displayMonth = comps.month ?? displayMonth
            selectedDate = now
        }
    }

    private func moveSelectedDay(by delta: Int) {
        let cal = CalendarEngine.gregorianCalendar()
        guard let nextDate = cal.date(byAdding: .day, value: delta, to: selectedDate) else { return }
        let comps = cal.dateComponents([.year, .month], from: nextDate)
        withAnimation(.easeOut(duration: 0.12)) {
            selectedDate = nextDate
            if let y = comps.year, let m = comps.month, (y != displayYear || m != displayMonth) {
                displayYear = y
                displayMonth = m
            }
        }
    }

    private func openSystemCalendar(on date: Date) {
        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        if let y = comps.year, let m = comps.month, let d = comps.day {
            let source = """
            set targetDate to current date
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
            switch event.keyCode {
            case 123: // Left arrow
                moveSelectedDay(by: -1)
                return nil
            case 124: // Right arrow
                moveSelectedDay(by: 1)
                return nil
            case 125: // Down arrow
                moveSelectedDay(by: 7)
                return nil
            case 126: // Up arrow
                moveSelectedDay(by: -7)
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
