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
                suitability: .best,
                remoteHour: 14
            ),
            CityClockSnapshot(
                city: CityClock(countryNameZh: "英国", cityNameEn: "London", timeZoneID: "Europe/London"),
                dayLabel: "Yesterday",
                offsetHours: -8,
                localTimeText: "18:46",
                suitability: .avoid,
                remoteHour: 18
            ),
            CityClockSnapshot(
                city: CityClock(countryNameZh: "日本", cityNameEn: "Tokyo", timeZoneID: "Asia/Tokyo"),
                dayLabel: "Today",
                offsetHours: 1,
                localTimeText: "03:46",
                suitability: .okay,
                remoteHour: 3
            )
        ]

        XCTAssertEqual(WorldClockSummary.sharedAwakeCount(snapshots), 2)
        XCTAssertEqual(WorldClockSummary.topSharedAwakeCities(snapshots), ["美国 - New York", "日本 - Tokyo"])
    }

    func testCityClockDecodesStructuredContacts() throws {
        let data = """
        {
          "id": "00000000-0000-0000-0000-000000000001",
          "countryNameZh": "英国",
          "cityNameEn": "London",
          "timeZoneID": "Europe/London",
          "contacts": [
            {
              "id": "00000000-0000-0000-0000-000000000101",
              "label": "工作群",
              "platform": "telegram",
              "target": "london_team",
              "sortOrder": 0
            }
          ]
        }
        """.data(using: .utf8)!

        let city = try JSONDecoder().decode(CityClock.self, from: data)

        XCTAssertEqual(city.contacts.count, 1)
        XCTAssertEqual(city.contacts.first?.label, "工作群")
        XCTAssertEqual(city.contacts.first?.platform, .telegram)
        XCTAssertEqual(city.contacts.first?.target, "london_team")
    }

    func testWorldClockSettingsDecodesContactDisplayStyle() throws {
        let data = """
        {
          "localAwake": {
            "startHour": 9,
            "endHour": 1
          },
          "cityDefaultAwake": {
            "startHour": 8,
            "endHour": 23
          },
          "pinnedCityIDs": [],
          "timeFontSize": 56,
          "contactDisplayStyle": "icon"
        }
        """.data(using: .utf8)!

        let settings = try JSONDecoder().decode(WorldClockSettings.self, from: data)

        XCTAssertEqual(settings.contactDisplayStyle, .icon)
    }

    func testContactPlatformBuildsLaunchURLForDiscord() {
        XCTAssertEqual(ContactPlatform.discord.launchURL(target: "design-room")?.absoluteString, "discord://")
    }

    func testContactPlatformBuildsLaunchURLForDiscordInviteLink() {
        XCTAssertEqual(
            ContactPlatform.discord.launchURL(target: "https://discord.gg/teamroom")?.absoluteString,
            "discord://"
        )
    }

    func testContactPlatformBuildsLaunchURLForDiscordUserID() {
        XCTAssertEqual(
            ContactPlatform.discord.launchURL(target: "123456789012345678")?.absoluteString,
            "discord://"
        )
    }

    func testContactPlatformBuildsLaunchURLForTelegramUsername() {
        XCTAssertEqual(
            ContactPlatform.telegram.launchURL(target: "@london_team")?.absoluteString,
            "tg://resolve?domain=london_team"
        )
    }

    func testContactPlatformBuildsLaunchURLForTelegramTMeLink() {
        XCTAssertEqual(
            ContactPlatform.telegram.launchURL(target: "https://t.me/london_team")?.absoluteString,
            "tg://resolve?domain=london_team"
        )
    }

    func testContactPlatformBuildsLaunchURLForTelegramPhone() {
        XCTAssertEqual(
            ContactPlatform.telegram.launchURL(target: "+86 13800138000")?.absoluteString,
            "tg://resolve?phone=8613800138000"
        )
    }

    func testContactPlatformBuildsLaunchURLForWhatsAppPhone() {
        XCTAssertEqual(
            ContactPlatform.whatsapp.launchURL(target: "+86 138-0013-8000")?.absoluteString,
            "whatsapp://"
        )
    }

    func testContactPlatformFallsBackToWhatsAppAppLaunch() {
        XCTAssertEqual(
            ContactPlatform.whatsapp.launchURL(target: "@alex_friend")?.absoluteString,
            "whatsapp://"
        )
    }

    func testContactPlatformBuildsLaunchURLForWhatsAppApiLink() {
        XCTAssertEqual(
            ContactPlatform.whatsapp.launchURL(target: "https://api.whatsapp.com/send?phone=8613800138000")?.absoluteString,
            "whatsapp://"
        )
    }

    func testContactPlatformBuildsLaunchURLForWhatsAppGroupLink() {
        XCTAssertEqual(
            ContactPlatform.whatsapp.launchURL(target: "https://chat.whatsapp.com/ABCDefGhIjK")?.absoluteString,
            "whatsapp://"
        )
    }

    func testContactPlatformBuildsLaunchURLForVKLink() {
        XCTAssertEqual(
            ContactPlatform.vk.launchURL(target: "https://vk.com/id123456")?.absoluteString,
            "vk://"
        )
    }

    func testContactPlatformBuildsLaunchURLForInstagramUsername() {
        XCTAssertEqual(
            ContactPlatform.instagram.launchURL(target: "@design_friend")?.absoluteString,
            "instagram://"
        )
    }

    func testBeijingRelativeOffsetLabelFormatsNegativeOffset() {
        let date = makeDate(year: 2026, month: 3, day: 16, hour: 12, minute: 0)
        let label = TimeZoneOffsetFormatter.beijingRelativeOffsetLabel(
            for: TimeZone(identifier: "America/New_York")!,
            now: date
        )

        XCTAssertEqual(label, "北京时间 -12")
    }

    func testBeijingRelativeOffsetLabelFormatsPositiveOffset() {
        let date = makeDate(year: 2026, month: 3, day: 16, hour: 12, minute: 0)
        let label = TimeZoneOffsetFormatter.beijingRelativeOffsetLabel(
            for: TimeZone(identifier: "Asia/Tokyo")!,
            now: date
        )

        XCTAssertEqual(label, "北京时间 +1")
    }

    func testContactPreviewReturnsFirstTwoContactsAndOverflowCount() {
        let contacts = [
            CityContact(label: "工作群", platform: .telegram, target: "group", sortOrder: 0),
            CityContact(label: "同事A", platform: .wechat, target: "alice", sortOrder: 1),
            CityContact(label: "Discord", platform: .discord, target: "design-room", sortOrder: 2)
        ]

        let preview = CityContactPreview.make(from: contacts, limit: 2)

        XCTAssertEqual(preview.visibleContacts.map(\.label), ["工作群", "同事A"])
        XCTAssertEqual(preview.overflowCount, 1)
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
