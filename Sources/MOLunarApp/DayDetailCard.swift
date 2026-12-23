import MOLunarCore
import SwiftUI

struct DayDetailCard: View {
    let day: CalendarDayItem
    let accentColor: Color
    let events: [CalendarEventItem]
    let showEventsSection: Bool
    let isEventsAuthorized: Bool
    let onOpenSystemCalendar: () -> Void
    let onRequestEventsAccess: () -> Void

    private var relativeText: String {
        CalendarEngine.relativeDayLabel(for: day.date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                HStack(alignment: .bottom, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(day.month)月\(day.day)日")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                        Text(CalendarEngine.weekdayChinese(day.weekday))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.74))
                    }
                    .fixedSize(horizontal: true, vertical: false)

                    if !day.tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
                                ForEach(day.tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(tagForeground(for: tag))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1.5)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(tagBackground(for: tag))
                                        )
                                }
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Spacer(minLength: 4)

                Text(relativeText)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(day.isToday ? accentColor : Color.primary.opacity(0.74))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule(style: .continuous)
                            .fill(day.isToday ? accentColor.opacity(0.14) : Color.primary.opacity(0.06))
                    )
                    .fixedSize(horizontal: true, vertical: false)
            }
            .frame(height: 20)

            Text(day.lunar.fullDescription)
                .font(.system(size: 11.5))
                .foregroundStyle(Color.primary.opacity(0.82))

            // 干支行
            HStack(spacing: 5) {
                Text("\(day.lunar.ganzhiYear)\(day.lunar.zodiac)年 · \(day.lunar.ganzhiMonth)月 · \(day.lunar.ganzhiDay)日")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.primary.opacity(0.68))

                Spacer(minLength: 4)

                Button(action: onOpenSystemCalendar) {
                    Image(systemName: "arrow.up.right.square")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.68))
                }
                .buttonStyle(.plain)
                .help("在系统日历中打开")
            }

            if showEventsSection {
                Divider()
                    .opacity(0.45)

                if !isEventsAuthorized {
                    HStack {
                        Text("未授权读取系统日历")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("去授权") {
                            onRequestEventsAccess()
                        }
                        .font(.system(size: 11, weight: .medium))
                        .buttonStyle(.plain)
                        .foregroundStyle(accentColor)
                    }
                } else if events.isEmpty {
                    Text("当日无日程")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                } else {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(events.prefix(4)) { event in
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(event.color)
                                    .frame(width: 6, height: 6)
                                Text(event.timeText)
                                    .font(.system(size: 10.5, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                    .frame(width: 34, alignment: .leading)
                                Text(event.title)
                                    .font(.system(size: 11.5))
                                    .lineLimit(1)
                                Spacer()
                            }
                        }
                        if events.count > 4 {
                            Text("还有 \(events.count - 4) 项日程…")
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.045))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75)
                )
        )
    }

    private func tagForeground(for tag: String) -> Color {
        if tag.contains("休") { return ThemePalette.restBadgeForeground }
        if tag.contains("班") { return ThemePalette.workBadgeForeground }
        if SolarTermEngine.termNames.contains(tag) { return ThemePalette.solarTermColor }
        return ThemePalette.festivalColor
    }

    private func tagBackground(for tag: String) -> Color {
        if tag.contains("休") { return ThemePalette.restBadgeBackground }
        if tag.contains("班") { return ThemePalette.workBadgeBackground }
        if SolarTermEngine.termNames.contains(tag) { return ThemePalette.solarTermColor.opacity(0.12) }
        return ThemePalette.festivalColor.opacity(0.11)
    }
}
