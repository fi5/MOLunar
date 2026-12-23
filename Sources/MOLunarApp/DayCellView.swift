import MOLunarCore
import SwiftUI

struct DayCellView: View {
    let day: CalendarDayItem
    let isSelected: Bool
    let accentColor: Color
    let showLunar: Bool
    let showSolarTerms: Bool
    let showHolidayBadges: Bool
    let eventColors: [Color]
    let onSelect: () -> Void
    let onDoubleClick: () -> Void

    @State private var isHovered = false

    private var subtitle: (text: String, kind: CalendarDayItem.SubtitleKind) {
        day.subtitle(showSolarTerms: showSolarTerms, showLunar: showLunar)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 1) {
                Text("\(day.day)")
                    .font(.system(
                        size: 14,
                        weight: day.isToday || isSelected ? .semibold : (day.isCurrentMonth ? .medium : .regular),
                        design: .rounded
                    ))
                    .monospacedDigit()
                    .foregroundStyle(dayTextColor)

                if !subtitle.text.isEmpty {
                    Text(subtitle.text)
                        .font(.system(size: 10, weight: subtitleWeight))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(subtitleColor)
                } else {
                    Text(" ")
                        .font(.system(size: 10))
                }

                // Event dots
                HStack(spacing: 2.5) {
                    ForEach(Array(eventColors.prefix(3).enumerated()), id: \.offset) { _, color in
                        Circle()
                            .fill(day.isToday ? Color.white.opacity(0.92) : color)
                            .frame(width: 3.5, height: 3.5)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .padding(.top, 2)
            .background(backgroundView)
            .overlay(selectionBorder)

            if showHolidayBadges, let holiday = day.holiday {
                Text(holiday.status == .rest ? "休" : "班")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(holidayBadgeForeground(holiday.status))
                    .padding(.horizontal, 2.8)
                    .padding(.vertical, 0.5)
                    .background(
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            .fill(holidayBadgeBackground(holiday.status))
                    )
                    .offset(x: -2, y: 2)
            }
        }
        .opacity(day.isCurrentMonth ? 1.0 : 0.68)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isHovered = hovering
            }
        }
        .onTapGesture(count: 2) {
            onDoubleClick()
        }
        .onTapGesture {
            onSelect()
        }
    }

    @ViewBuilder
    private var backgroundView: some View {
        if day.isToday {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(accentColor)
                .shadow(color: accentColor.opacity(0.28), radius: 4, x: 0, y: 2)
        } else if isSelected {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(accentColor.opacity(0.14))
        } else if isHovered {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.065))
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private var selectionBorder: some View {
        if isSelected && !day.isToday {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(accentColor.opacity(0.55), lineWidth: 1.2)
        }
    }

    private var dayTextColor: Color {
        if day.isToday {
            return .white
        }
        if let holiday = day.holiday, holiday.status == .work {
            return .primary
        }
        if day.isWeekend && day.isCurrentMonth {
            return ThemePalette.weekendTextColor
        }
        return .primary
    }

    private var subtitleWeight: Font.Weight {
        switch subtitle.kind {
        case .festival, .solarTerm, .lunarMonth:
            return .medium
        default:
            return .regular
        }
    }

    private var subtitleColor: Color {
        if day.isToday {
            return Color.white.opacity(0.95)
        }
        switch subtitle.kind {
        case .festival:
            return ThemePalette.festivalColor
        case .solarTerm:
            return ThemePalette.solarTermColor
        case .lunarMonth:
            return accentColor
        case .lunar:
            return Color.primary.opacity(0.78)
        case .none:
            return .clear
        }
    }

    private func holidayBadgeForeground(_ status: HolidayStatus) -> Color {
        if day.isToday {
            return .white
        }
        return status == .rest ? ThemePalette.restBadgeForeground : ThemePalette.workBadgeForeground
    }

    private func holidayBadgeBackground(_ status: HolidayStatus) -> Color {
        if day.isToday {
            return Color.white.opacity(0.24)
        }
        return status == .rest ? ThemePalette.restBadgeBackground : ThemePalette.workBadgeBackground
    }
}
