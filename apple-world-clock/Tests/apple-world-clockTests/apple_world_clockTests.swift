import XCTest
@testable import apple_world_clock

final class AppleWorldClockTests: XCTestCase {
    func testCityDisplayNameUsesCountryChineseAndCityEnglish() {
        let city = CityClock(
            countryNameZh: "美国",
            cityNameEn: "New York",
            timeZoneID: "America/New_York"
        )

        XCTAssertEqual(city.displayName, "美国 - New York")
    }

    func testOffsetLabelFormatsPlusAndMinusHours() {
        XCTAssertEqual(ClockEngine.offsetLabel(hours: -12), "-12HRS")
        XCTAssertEqual(ClockEngine.offsetLabel(hours: 3), "+3HRS")
    }

    func testDayRelationLabelSupportsYesterdayTodayTomorrow() {
        let calendar = Calendar(identifier: .gregorian)
        let reference = makeDate(
            year: 2026,
            month: 3,
            day: 14,
            hour: 1,
            minute: 0
        )
        let localTZ = TimeZone(identifier: "Asia/Shanghai")
        let nyTZ = TimeZone(identifier: "America/New_York")

        XCTAssertNotNil(localTZ)
        XCTAssertNotNil(nyTZ)

        let label = ClockEngine.dayRelationLabel(
            localNow: reference,
            localTimeZone: localTZ!,
            cityTimeZone: nyTZ!,
            calendar: calendar
        )
        XCTAssertEqual(label, "Yesterday")
    }

    func testOverlapWhenBothAwakeIsBest() {
        let local = AwakeWindow(startHour: 9, endHour: 1)
        let remote = AwakeWindow(startHour: 8, endHour: 23)

        let result = ClockEngine.contactSuitability(
            localHour: 10,
            remoteHour: 15,
            localAwake: local,
            remoteAwake: remote
        )
        XCTAssertEqual(result, .best)
    }

    func testOverlapNearSleepBoundaryIsOkay() {
        let local = AwakeWindow(startHour: 9, endHour: 1)
        let remote = AwakeWindow(startHour: 8, endHour: 23)

        let result = ClockEngine.contactSuitability(
            localHour: 22,
            remoteHour: 22,
            localAwake: local,
            remoteAwake: remote
        )
        XCTAssertEqual(result, .okay)
    }

    func testAnySideSleepingIsAvoid() {
        let local = AwakeWindow(startHour: 9, endHour: 1)
        let remote = AwakeWindow(startHour: 8, endHour: 23)

        let result = ClockEngine.contactSuitability(
            localHour: 3,
            remoteHour: 15,
            localAwake: local,
            remoteAwake: remote
        )
        XCTAssertEqual(result, .avoid)
    }

    func testSummaryPicksOnlyContactableCities() {
        let snapshots = [
            CityClockSnapshot(
                city: CityClock(countryNameZh: "美国", cityNameEn: "New York", timeZoneID: "America/New_York"),
                dayLabel: "Yesterday",
                offsetHours: -12,
                localTimeText: "14:46",
                suitability: .best
            ),
            CityClockSnapshot(
                city: CityClock(countryNameZh: "英国", cityNameEn: "London", timeZoneID: "Europe/London"),
                dayLabel: "Yesterday",
                offsetHours: -8,
                localTimeText: "18:46",
                suitability: .avoid
            ),
            CityClockSnapshot(
                city: CityClock(countryNameZh: "日本", cityNameEn: "Tokyo", timeZoneID: "Asia/Tokyo"),
                dayLabel: "Today",
                offsetHours: 1,
                localTimeText: "03:46",
                suitability: .okay
            )
        ]

        XCTAssertEqual(WorldClockSummary.sharedAwakeCount(snapshots), 2)
        XCTAssertEqual(WorldClockSummary.topSharedAwakeCities(snapshots), ["美国 - New York", "日本 - Tokyo"])
    }

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int
    ) -> Date {
        var comps = DateComponents()
        comps.calendar = Calendar(identifier: .gregorian)
        comps.timeZone = TimeZone(secondsFromGMT: 0)
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        return comps.date!
    }
}
