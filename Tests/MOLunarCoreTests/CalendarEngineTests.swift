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

    @Test("在线节假日 JSON 解析、校验与覆盖")
    func testOnlineHolidayParsingAndOverride() throws {
        defer { HolidayStore.clearOverrides(year: 2028) }

        let validJSON = """
        {
          "year": 2028,
          "days": [
            {"name": "元旦", "date": "2028-01-01", "isOffDay": true},
            {"name": "元旦", "date": "2028-01-02", "isOffDay": true},
            {"name": "元旦", "date": "2028-01-03", "isOffDay": true},
            {"name": "春节", "date": "2028-01-26", "isOffDay": true},
            {"name": "春节", "date": "2028-01-27", "isOffDay": true},
            {"name": "春节", "date": "2028-01-28", "isOffDay": true},
            {"name": "春节", "date": "2028-01-29", "isOffDay": true},
            {"name": "春节", "date": "2028-01-30", "isOffDay": true},
            {"name": "春节", "date": "2028-01-23", "isOffDay": false},
            {"name": "春节", "date": "2028-02-05", "isOffDay": false}
          ]
        }
        """.data(using: .utf8)!

        let parsed = try HolidayStore.parseAndValidate(data: validJSON, expectedYear: 2028)
        #expect(parsed.count == 10)
        HolidayStore.applyOverride(year: 2028, records: parsed)

        #expect(HolidayStore.statutoryHoliday(year: 2028, month: 1, day: 1)?.status == .rest)
        #expect(HolidayStore.statutoryHoliday(year: 2028, month: 1, day: 23)?.status == .work)
        #expect(HolidayStore.loadedYears().contains(2028))

        // 年份不匹配应报错拒绝
        #expect(throws: HolidayParseError.self) {
            _ = try HolidayStore.parseAndValidate(data: validJSON, expectedYear: 2029)
        }
    }

    @Test("脏数据校验拒绝（条目过少与非法日期）")
    func testInvalidHolidayJSONRejected() {
        let tooFew = """
        {"year": 2029, "days": [{"name": "元旦", "date": "2029-01-01", "isOffDay": true}]}
        """.data(using: .utf8)!

        #expect(throws: HolidayParseError.self) {
            _ = try HolidayStore.parseAndValidate(data: tooFew, expectedYear: 2029)
        }

        let badDate = """
        {
          "year": 2029,
          "days": [
            {"name": "元旦", "date": "2029-02-30", "isOffDay": true},
            {"name": "元旦", "date": "2029-01-02", "isOffDay": true},
            {"name": "元旦", "date": "2029-01-03", "isOffDay": true},
            {"name": "春节", "date": "2029-02-12", "isOffDay": true},
            {"name": "春节", "date": "2029-02-13", "isOffDay": true},
            {"name": "春节", "date": "2029-02-14", "isOffDay": true},
            {"name": "春节", "date": "2029-02-15", "isOffDay": true},
            {"name": "春节", "date": "2029-02-16", "isOffDay": true},
            {"name": "春节", "date": "2029-02-17", "isOffDay": true},
            {"name": "春节", "date": "2029-02-18", "isOffDay": false}
          ]
        }
        """.data(using: .utf8)!

        #expect(throws: HolidayParseError.self) {
            _ = try HolidayStore.parseAndValidate(data: badDate, expectedYear: 2029)
        }
    }

    @Test("版本号语义比较")
    func testAppVersionComparator() {
        #expect(AppVersionComparator.isNewer(latest: "v1.0.1", than: "1.0.0") == true)
        #expect(AppVersionComparator.isNewer(latest: "1.1", than: "1.0.9") == true)
        #expect(AppVersionComparator.isNewer(latest: "v2.0.0", than: "1.9.9") == true)
        #expect(AppVersionComparator.isNewer(latest: "v1.0.0", than: "1.0.0") == false)
        #expect(AppVersionComparator.isNewer(latest: "1.0.0", than: "1.0.2") == false)
    }

    @Test("菜单栏显示项自由组合格式化")
    func testMenuBarDisplayOptionsFormatting() {
        // 2026-10-01 周四 国庆节 休
        let nationalDay = makeDate(2026, 10, 1)
        let fullChinese = MenuBarDisplayOptions(
            showIcon: false,
            showDate: true,
            dateFormat: .chinese,
            showWeekday: true,
            showLunar: true,
            showFestival: true,
            showHolidayBadge: true
        )
        let title = MenuBarDisplayOptions.formatTitle(for: nationalDay, options: fullChinese)
        #expect(title.contains("10月1日"))
        #expect(title.contains("周四"))
        #expect(title.contains("国庆节"))
        #expect(title.contains("休"))

        let compactSlash = MenuBarDisplayOptions(
            showIcon: false,
            showDate: true,
            dateFormat: .slash,
            showWeekday: true,
            showLunar: false,
            showFestival: false,
            showHolidayBadge: false
        )
        #expect(MenuBarDisplayOptions.formatTitle(for: nationalDay, options: compactSlash) == "10/1 周四")

        let dashShort = MenuBarDisplayOptions(
            showIcon: false,
            showDate: true,
            dateFormat: .dash,
            showWeekday: true,
            weekdayFormat: .short,
            showLunar: false,
            showFestival: false,
            showHolidayBadge: false
        )
        #expect(MenuBarDisplayOptions.formatTitle(for: nationalDay, options: dashShort) == "10-1 四")

        // 全不勾选时自动回退显示图标
        let empty = MenuBarDisplayOptions(
            showIcon: false,
            showDate: false,
            showWeekday: false,
            showLunar: false,
            showFestival: false,
            showHolidayBadge: false
        )
        #expect(MenuBarDisplayOptions.formatTitle(for: nationalDay, options: empty).isEmpty)
        #expect(empty.effectiveShowIcon == true)
    }
}
