import Foundation
import Testing
@testable import MOLunarCore

@Suite("MOLunarCore 日历引擎测试")
struct CalendarEngineTests {
    private func makeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let cal = CalendarEngine.gregorianCalendar()
        return cal.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test("2026 年春节公历转农历")
    func testSpringFestival2026() {
        let date = makeDate(2026, 2, 17)
        let info = LunarEngine.lunarInfo(for: date)
        #expect(info.month == 1)
        #expect(info.day == 1)
        #expect(info.isLeapMonth == false)
        #expect(info.ganzhiYear == "丙午")
        #expect(info.zodiac == "马")
        #expect(info.compactLabel == "正月")
    }

    @Test("2026 年除夕判断")
    func testNewYearsEve2026() {
        let eve = makeDate(2026, 2, 16)
        #expect(LunarEngine.isChineseNewYearsEve(date: eve) == true)
        let item = CalendarEngine.dayItem(for: eve)
        #expect(item.lunarFestival == "除夕")
    }

    @Test("2025 年春节与闰六月")
    func testLeapMonth2025() {
        let leapStart = makeDate(2025, 7, 25)
        let info = LunarEngine.lunarInfo(for: leapStart)
        #expect(info.month == 6)
        #expect(info.day == 1)
        #expect(info.isLeapMonth == true)
        #expect(info.monthName == "闰六月")
    }

    @Test("2000-01-01 干支日基准校验（戊午日）")
    func testGanzhiDayEpoch() {
        let date = makeDate(2000, 1, 1)
        let info = LunarEngine.lunarInfo(for: date)
        #expect(info.ganzhiDay == "戊午")
    }

    @Test("2026 年二十四节气关键日期")
    func testSolarTerms2026() {
        let terms = SolarTermEngine.solarTerms(for: 2026)
        #expect(terms.count == 24)
        #expect(SolarTermEngine.solarTerm(year: 2026, month: 2, day: 4) == "立春")
        #expect(SolarTermEngine.solarTerm(year: 2026, month: 4, day: 5) == "清明")
        #expect(SolarTermEngine.solarTerm(year: 2026, month: 12, day: 22) == "冬至")
    }

    @Test("法定节假日与调休角标")
    func testHolidayRecords() {
        let rest = HolidayStore.statutoryHoliday(year: 2026, month: 10, day: 1)
        #expect(rest?.status == .rest)
        #expect(rest?.name == "国庆节")

        let work = HolidayStore.statutoryHoliday(year: 2026, month: 10, day: 10)
        #expect(work?.status == .work)

        // 2027 年春节与调休
        let rest2027 = HolidayStore.statutoryHoliday(year: 2027, month: 2, day: 5)
        #expect(rest2027?.status == .rest)
        #expect(rest2027?.name == "春节")

        let work2027 = HolidayStore.statutoryHoliday(year: 2027, month: 1, day: 31)
        #expect(work2027?.status == .work)

        let labor2027 = HolidayStore.statutoryHoliday(year: 2027, month: 5, day: 8)
        #expect(labor2027?.status == .work)
    }

    @Test("月视图网格完整性（42 格）")
    func testMonthGridCount() {
        let gridMon = CalendarEngine.buildMonthGrid(year: 2026, month: 12, weekStart: .monday, referenceToday: makeDate(2026, 12, 21))
        #expect(gridMon.days.count == 42)
        #expect(gridMon.weekdaySymbols.first == "一")
        #expect(gridMon.days.contains { $0.id == "2026-12-21" && $0.isToday })

        let gridSun = CalendarEngine.buildMonthGrid(year: 2026, month: 12, weekStart: .sunday, referenceToday: makeDate(2026, 12, 21))
        #expect(gridSun.days.count == 42)
        #expect(gridSun.weekdaySymbols.first == "日")
    }

    @Test("相对日期文案")
    func testRelativeLabels() {
        let today = makeDate(2026, 12, 21)
        #expect(CalendarEngine.relativeDayLabel(for: makeDate(2026, 12, 21), referenceToday: today) == "今天")
        #expect(CalendarEngine.relativeDayLabel(for: makeDate(2026, 12, 22), referenceToday: today) == "明天")
        #expect(CalendarEngine.relativeDayLabel(for: makeDate(2026, 12, 24), referenceToday: today) == "3天后")
        #expect(CalendarEngine.relativeDayLabel(for: makeDate(2026, 12, 19), referenceToday: today) == "前天")
        #expect(CalendarEngine.relativeDayLabel(for: makeDate(2026, 12, 18), referenceToday: today) == "3天前")
    }
}
