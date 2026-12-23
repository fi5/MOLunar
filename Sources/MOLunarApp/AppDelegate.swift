import AppKit
import MOLunarCore
import SwiftUI

extension Notification.Name {
    static let molunarResetToToday = Notification.Name("MOLunarResetToToday")
    static let molunarOpenSettings = Notification.Name("MOLunarOpenSettings")
    static let molunarShowCalendar = Notification.Name("MOLunarShowCalendar")
}

private final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let settings = AppSettings()
    private let eventManager = EventKitManager()
    private let holidayUpdater = HolidayUpdater()
    private let appUpdater = AppUpdater()

    private var statusItem: NSStatusItem!
    private var panel: FloatingPanel!
    private var hostingController: NSHostingController<CalendarPopoverView>!
    private var globalClickMonitor: Any?
    private var dayChangeTimer: Timer?
    private var dayChangeObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var isPanelShown = false

    private let panelRightMargin: CGFloat = 10
    private let panelTopGap: CGFloat = 6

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
        setupPanel()
        scheduleDayRefresh()

        Task {
            await holidayUpdater.autoUpdateNextYearIfNeeded(enabled: settings.autoUpdateHolidays)
            await appUpdater.autoCheckIfNeeded(enabled: settings.autoCheckAppUpdates)
        }

        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleDayDidChange()
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleDayDidChange()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        dayChangeTimer?.invalidate()
        dayChangeTimer = nil
        removeGlobalClickMonitor()
        if let dayChangeObserver {
            NotificationCenter.default.removeObserver(dayChangeObserver)
            self.dayChangeObserver = nil
        }
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.autosaveName = "MOLunarStatusItem"
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusBarClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateStatusButtonTitle()
    }

    private func updateStatusButtonTitle() {
        guard let button = statusItem.button else { return }

        let now = Date()
        let options = settings.menuBarDisplayOptions
        let titleText = MenuBarDisplayOptions.formatTitle(for: now, options: options)
        let shouldShowIcon = options.effectiveShowIcon

        if shouldShowIcon {
            let icon = NSImage(systemSymbolName: "calendar", accessibilityDescription: "MOLunar")
            icon?.isTemplate = true
            button.image = icon
            button.imagePosition = titleText.isEmpty ? .imageOnly : .imageLeading
            button.title = titleText.isEmpty ? "" : " \(titleText)"
        } else {
            button.image = nil
            button.imagePosition = .noImage
            button.title = titleText
        }
        button.font = .menuBarFont(ofSize: 0)
    }

    private func setupPanel() {
        let contentView = CalendarPopoverView(
            settings: settings,
            eventManager: eventManager,
            holidayUpdater: holidayUpdater,
            appUpdater: appUpdater,
            onDismiss: { [weak self] in
                self?.hidePanel()
            },
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )

        hostingController = NSHostingController(rootView: contentView)
        hostingController.view.wantsLayer = true
        hostingController.view.layer?.cornerRadius = 14
        hostingController.view.layer?.masksToBounds = true
        hostingController.view.layoutSubtreeIfNeeded()

        let panel = FloatingPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentViewController = hostingController
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.delegate = self

        self.panel = panel
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePanel()
            return
        }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePanel()
        }
    }

    private func togglePanel() {
        if isPanelShown {
            hidePanel()
        } else {
            showPanel(openSettings: false)
        }
    }

    private func showPanel(openSettings: Bool) {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        updateStatusButtonTitle()

        if openSettings {
            NotificationCenter.default.post(name: .molunarOpenSettings, object: nil)
        } else {
            NotificationCenter.default.post(name: .molunarShowCalendar, object: nil)
        }

        // 让 SwiftUI 完成布局以拿到准确高度
        hostingController.view.layoutSubtreeIfNeeded()
        let fittingSize = hostingController.view.fittingSize
        let panelWidth = max(344, fittingSize.width)
        let panelHeight = max(200, fittingSize.height)

        let buttonRectInWindow = button.convert(button.bounds, to: nil)
        let buttonRectOnScreen = buttonWindow.convertToScreen(buttonRectInWindow)
        let screenFrame = (buttonWindow.screen ?? NSScreen.main)?.visibleFrame ?? NSScreen.main?.frame ?? .zero

        // 尽量以状态栏按钮居中对齐，同时右侧保留自然缝隙，避免贴边显得被遮挡
        var originX = buttonRectOnScreen.midX - panelWidth / 2
        let maxX = screenFrame.maxX - panelWidth - panelRightMargin
        let minX = screenFrame.minX + panelRightMargin
        originX = min(max(originX, minX), maxX)

        let originY = buttonRectOnScreen.minY - panelHeight - panelTopGap

        panel.setFrame(NSRect(x: originX, y: originY, width: panelWidth, height: panelHeight), display: true)
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.14
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }

        isPanelShown = true
        installGlobalClickMonitor()
    }

    private func hidePanel() {
        guard isPanelShown else { return }
        isPanelShown = false
        removeGlobalClickMonitor()

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.10
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, !self.isPanelShown else { return }
                self.panel.orderOut(nil)
                NotificationCenter.default.post(name: .molunarShowCalendar, object: nil)
                NotificationCenter.default.post(name: .molunarResetToToday, object: nil)
            }
        })
    }

    private func installGlobalClickMonitor() {
        removeGlobalClickMonitor()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.hidePanel()
            }
        }
    }

    private func removeGlobalClickMonitor() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
    }

    private func showContextMenu() {
        if isPanelShown {
            hidePanel()
        }
        let menu = NSMenu()
        menu.addItem(withTitle: "偏好设置…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "退出 MOLunar", action: #selector(menuQuit), keyEquivalent: "q")
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpenSettings() {
        showPanel(openSettings: true)
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }

    func openSettingsWindow() {
        showPanel(openSettings: true)
    }

    func windowDidResignKey(_ notification: Notification) {
        // 如果点击的是系统日历/其他应用且面板仍显示，自动收起
        if isPanelShown && !NSApp.isActive {
            hidePanel()
        }
    }

    private func handleDayDidChange() {
        updateStatusButtonTitle()
        scheduleDayRefresh()
        NotificationCenter.default.post(name: .molunarResetToToday, object: nil)
    }

    private func scheduleDayRefresh() {
        dayChangeTimer?.invalidate()
        let now = Date()
        let cal = CalendarEngine.gregorianCalendar()
        let seconds = cal.component(.second, from: now)
        let delay = max(1.0, TimeInterval(60 - seconds) + 0.5)
        dayChangeTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.updateStatusButtonTitle()
                self?.scheduleDayRefresh()
            }
        }
        dayChangeTimer?.tolerance = 2.0
    }
}
