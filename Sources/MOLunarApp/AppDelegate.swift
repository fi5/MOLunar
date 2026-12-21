import AppKit
import MOLunarCore
import SwiftUI

extension Notification.Name {
    static let molunarResetToToday = Notification.Name("MOLunarResetToToday")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let settings = AppSettings()
    private let eventManager = EventKitManager()
    private let holidayUpdater = HolidayUpdater()
    private let appUpdater = AppUpdater()

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var dayChangeTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        settings.onMenuBarAppearanceChange = { [weak self] in
            self?.updateStatusButtonTitle()
        }
        settings.onEventsSettingChange = { [weak self] enabled in
            guard let self, enabled else { return }
            Task {
                await self.eventManager.requestAccessIfNeeded()
                let cal = CalendarEngine.gregorianCalendar()
                let comps = cal.dateComponents([.year, .month], from: Date())
                if let y = comps.year, let m = comps.month {
                    self.eventManager.loadEvents(forMonth: y, month: m)
                }
            }
        }

        setupStatusItem()
        setupPopover()
        scheduleDayRefresh()

        Task {
            await holidayUpdater.autoUpdateNextYearIfNeeded(enabled: settings.autoUpdateHolidays)
            await appUpdater.autoCheckIfNeeded(enabled: settings.autoCheckAppUpdates)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleDayDidChange),
            name: .NSCalendarDayChanged,
            object: nil
        )
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusBarClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateStatusButtonTitle()
    }

    private func updateStatusButtonTitle() {
        guard let button = statusItem.button else { return }

        let now = Date()
        let cal = CalendarEngine.gregorianCalendar()
        let comps = cal.dateComponents([.month, .day, .weekday], from: now)
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        let weekdayShort: String = {
            switch comps.weekday {
            case 1: return "周日"
            case 2: return "周一"
            case 3: return "周二"
            case 4: return "周三"
            case 5: return "周四"
            case 6: return "周五"
            case 7: return "周六"
            default: return ""
            }
        }()

        let icon = NSImage(systemSymbolName: "calendar", accessibilityDescription: "MOLunar")
        icon?.isTemplate = true
        button.image = icon
        button.imagePosition = .imageLeading

        switch settings.menuBarStyle {
        case .iconOnly:
            button.title = ""
            button.imagePosition = .imageOnly
        case .iconAndDate:
            button.title = " \(m)/\(d) \(weekdayShort)"
            button.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        case .iconDateAndLunar:
            let lunar = LunarEngine.lunarInfo(for: now)
            button.title = " \(m)/\(d) \(lunar.monthName)\(lunar.dayName)"
            button.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        }
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        let contentView = CalendarPopoverView(
            settings: settings,
            eventManager: eventManager,
            holidayUpdater: holidayUpdater,
            appUpdater: appUpdater,
            onOpenSettings: { [weak self] in
                self?.popover.performClose(nil)
                self?.openSettingsWindow()
            },
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )
        let hostingController = NSHostingController(rootView: contentView)
        popover.contentViewController = hostingController
        // 预热视图层级，避免首次点击菜单栏时卡顿
        hostingController.view.layoutSubtreeIfNeeded()
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            updateStatusButtonTitle()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "偏好设置…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "退出 MOLunar", action: #selector(menuQuit), keyEquivalent: "q")
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpenSettings() {
        openSettingsWindow()
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }

    func openSettingsWindow() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hosting = NSHostingController(
            rootView: SettingsView(
                settings: settings,
                holidayUpdater: holidayUpdater,
                appUpdater: appUpdater
            )
        )
        let window = NSWindow(contentViewController: hosting)
        window.title = "MOLunar 偏好设置"
        window.styleMask = [.titled, .closable]
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }

    func popoverDidClose(_ notification: Notification) {
        NotificationCenter.default.post(name: .molunarResetToToday, object: nil)
    }

    @objc private func handleDayDidChange() {
        updateStatusButtonTitle()
        NotificationCenter.default.post(name: .molunarResetToToday, object: nil)
    }

    private func scheduleDayRefresh() {
        dayChangeTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateStatusButtonTitle()
            }
        }
    }
}
