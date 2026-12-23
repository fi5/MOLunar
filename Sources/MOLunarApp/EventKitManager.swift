import AppKit
import EventKit
import Foundation
import MOLunarCore
import SwiftUI

struct CalendarEventItem: Identifiable, Sendable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let colorHex: String
    let calendarTitle: String

    var color: Color {
        Color(hex: colorHex) ?? .accentColor
    }

    var timeText: String {
        if isAllDay { return "全天" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(formatter.string(from: startDate))"
    }
}

@MainActor
final class EventKitManager: ObservableObject {
    private let store = EKEventStore()

    @Published var authorizationStatus: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
    @Published var eventsByDay: [String: [CalendarEventItem]] = [:]

    var isAuthorized: Bool {
        authorizationStatus == .fullAccess
    }

    func requestAccessIfNeeded() async {
        let status = EKEventStore.authorizationStatus(for: .event)
        authorizationStatus = status

        if status == .notDetermined {
            do {
                let granted = try await Self.requestFullAccess()
                authorizationStatus = granted ? .fullAccess : .denied
                if granted {
                    store.reset()
                }
            } catch {
                authorizationStatus = EKEventStore.authorizationStatus(for: .event)
            }
        }
    }

    private nonisolated static func requestFullAccess() async throws -> Bool {
        let requestStore = EKEventStore()
        return try await requestStore.requestFullAccessToEvents()
    }

    func loadEvents(forMonth year: Int, month: Int) {
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        guard isAuthorized else {
            eventsByDay = [:]
            return
        }

        let cal = CalendarEngine.gregorianCalendar()
        guard let monthStart = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let rangeStart = cal.date(byAdding: .day, value: -7, to: monthStart),
              let rangeEnd = cal.date(byAdding: .day, value: 42, to: monthStart) else {
            return
        }

        let predicate = store.predicateForEvents(withStart: rangeStart, end: rangeEnd, calendars: nil)
        let ekEvents = store.events(matching: predicate)

        var grouped: [String: [CalendarEventItem]] = [:]
        for event in ekEvents {
            let colorHex = event.calendar.color.toHexString() ?? "#248F80"
            let item = CalendarEventItem(
                id: event.eventIdentifier + "-" + String(event.startDate.timeIntervalSince1970),
                title: event.title ?? "无标题日程",
                startDate: event.startDate,
                endDate: event.endDate,
                isAllDay: event.isAllDay,
                colorHex: colorHex,
                calendarTitle: event.calendar.title
            )

            // Populate each day the event spans within the grid window
            var cursor = max(cal.startOfDay(for: event.startDate), cal.startOfDay(for: rangeStart))
            let startDate: Date = event.startDate
            let endDate: Date = event.endDate
            let effectiveEnd = endDate > startDate ? endDate.addingTimeInterval(-1) : startDate
            let lastDay = cal.startOfDay(for: effectiveEnd)
            let cappedEnd = min(lastDay, rangeEnd)

            while cursor <= cappedEnd {
                let comps = cal.dateComponents([.year, .month, .day], from: cursor)
                if let y = comps.year, let m = comps.month, let d = comps.day {
                    let key = HolidayStore.dateKey(year: y, month: m, day: d)
                    grouped[key, default: []].append(item)
                }
                guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
        }

        for (key, list) in grouped {
            grouped[key] = list.sorted { lhs, rhs in
                if lhs.isAllDay != rhs.isAllDay { return lhs.isAllDay }
                return lhs.startDate < rhs.startDate
            }
        }

        eventsByDay = grouped
    }

    func events(on dayId: String) -> [CalendarEventItem] {
        eventsByDay[dayId] ?? []
    }
}

private extension NSColor {
    func toHexString() -> String? {
        guard let rgb = usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

private extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
