import Foundation

public struct HolidayItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let dateText: String
    public let wikiURL: String?

    public init(name: String, dateText: String, wikiURL: String? = nil) {
        self.name = name
        self.dateText = dateText
        self.wikiURL = wikiURL
        self.id = "\(name)#\(dateText)"
    }
}

public enum HolidayCatalog {
    public static func currentHoliday(
        for city: CityClock,
        now: Date = Date(),
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> HolidayItem? {
        let list = fixedHolidays(for: city)
        guard !list.isEmpty else { return nil }

        let cityCalendar: Calendar = {
            var value = calendar
            value.timeZone = city.timeZone ?? .current
            return value
        }()
        let month = cityCalendar.component(.month, from: now)
        let day = cityCalendar.component(.day, from: now)

        guard let matched = list.first(where: { $0.month == month && $0.day == day }) else {
            return nil
        }

        let formatter = DateFormatter()
        formatter.calendar = cityCalendar
        formatter.dateFormat = "M月d日"
        return HolidayItem(
            name: matched.name,
            dateText: formatter.string(from: now),
            wikiURL: matched.wikiURL
        )
    }

    private static func fixedHolidays(for city: CityClock) -> [FixedHoliday] {
        let id = city.timeZoneID.lowercased()
        let name = city.countryNameZh
        if name.contains("美国") || id.hasPrefix("america/") {
            return us
        }
        if name.contains("日本") || id.hasPrefix("asia/tokyo") {
            return jp
        }
        if name.contains("英国") || id.hasPrefix("europe/london") {
            return uk
        }
        if name.contains("法国") || id.hasPrefix("europe/paris") {
            return fr
        }
        if name.contains("德国") || id.hasPrefix("europe/berlin") {
            return de
        }
        if name.contains("韩国") || id.hasPrefix("asia/seoul") {
            return kr
        }
        if name.contains("澳大利亚") || id.hasPrefix("australia/") {
            return au
        }
        if name.contains("中国") || id.hasPrefix("asia/shanghai") {
            return cn
        }
        return worldCommon
    }

    private struct FixedHoliday {
        let month: Int
        let day: Int
        let name: String
        let wikiURL: String?
    }

    private static let worldCommon = [
        FixedHoliday(month: 1, day: 1, name: "New Year's Day", wikiURL: "https://en.wikipedia.org/wiki/New_Year%27s_Day"),
        FixedHoliday(month: 12, day: 25, name: "Christmas", wikiURL: "https://en.wikipedia.org/wiki/Christmas")
    ]

    private static let us = [
        FixedHoliday(month: 1, day: 1, name: "New Year's Day", wikiURL: "https://en.wikipedia.org/wiki/New_Year%27s_Day"),
        FixedHoliday(month: 7, day: 4, name: "Independence Day", wikiURL: "https://en.wikipedia.org/wiki/Independence_Day_(United_States)"),
        FixedHoliday(month: 12, day: 25, name: "Christmas", wikiURL: "https://en.wikipedia.org/wiki/Christmas")
    ]

    private static let jp = [
        FixedHoliday(month: 1, day: 1, name: "元日", wikiURL: "https://ja.wikipedia.org/wiki/%E5%85%83%E6%97%A5"),
        FixedHoliday(month: 2, day: 11, name: "建国纪念日", wikiURL: "https://ja.wikipedia.org/wiki/%E5%BB%BA%E5%9B%BD%E8%A8%98%E5%BF%B5%E3%81%AE%E6%97%A5"),
        FixedHoliday(month: 11, day: 3, name: "文化日", wikiURL: "https://ja.wikipedia.org/wiki/%E6%96%87%E5%8C%96%E3%81%AE%E6%97%A5")
    ]

    private static let uk = [
        FixedHoliday(month: 1, day: 1, name: "New Year's Day", wikiURL: "https://en.wikipedia.org/wiki/New_Year%27s_Day"),
        FixedHoliday(month: 12, day: 25, name: "Christmas", wikiURL: "https://en.wikipedia.org/wiki/Christmas"),
        FixedHoliday(month: 12, day: 26, name: "Boxing Day", wikiURL: "https://en.wikipedia.org/wiki/Boxing_Day")
    ]

    private static let fr = [
        FixedHoliday(month: 1, day: 1, name: "Jour de l'An", wikiURL: "https://fr.wikipedia.org/wiki/Jour_de_l%27An"),
        FixedHoliday(month: 7, day: 14, name: "Bastille Day", wikiURL: "https://en.wikipedia.org/wiki/Bastille_Day"),
        FixedHoliday(month: 12, day: 25, name: "Noel", wikiURL: "https://fr.wikipedia.org/wiki/No%C3%ABl")
    ]

    private static let de = [
        FixedHoliday(month: 1, day: 1, name: "Neujahr", wikiURL: "https://de.wikipedia.org/wiki/Neujahr"),
        FixedHoliday(month: 10, day: 3, name: "Tag der Deutschen Einheit", wikiURL: "https://de.wikipedia.org/wiki/Tag_der_Deutschen_Einheit"),
        FixedHoliday(month: 12, day: 25, name: "Weihnachten", wikiURL: "https://de.wikipedia.org/wiki/Weihnachten")
    ]

    private static let kr = [
        FixedHoliday(month: 1, day: 1, name: "신정", wikiURL: "https://ko.wikipedia.org/wiki/%EC%8B%A0%EC%A0%95"),
        FixedHoliday(month: 3, day: 1, name: "삼일절", wikiURL: "https://ko.wikipedia.org/wiki/3%C2%B71_%EC%A0%88"),
        FixedHoliday(month: 8, day: 15, name: "광복절", wikiURL: "https://ko.wikipedia.org/wiki/%EA%B4%91%EB%B3%B5%EC%A0%88")
    ]

    private static let au = [
        FixedHoliday(month: 1, day: 1, name: "New Year's Day", wikiURL: "https://en.wikipedia.org/wiki/New_Year%27s_Day"),
        FixedHoliday(month: 1, day: 26, name: "Australia Day", wikiURL: "https://en.wikipedia.org/wiki/Australia_Day"),
        FixedHoliday(month: 12, day: 25, name: "Christmas", wikiURL: "https://en.wikipedia.org/wiki/Christmas")
    ]

    private static let cn = [
        FixedHoliday(month: 1, day: 1, name: "元旦", wikiURL: "https://zh.wikipedia.org/wiki/%E5%85%83%E6%97%A6"),
        FixedHoliday(month: 5, day: 1, name: "劳动节", wikiURL: "https://zh.wikipedia.org/wiki/%E5%9C%8B%E9%9A%9B%E5%8B%9E%E5%8B%95%E7%AF%80"),
        FixedHoliday(month: 10, day: 1, name: "国庆节", wikiURL: "https://zh.wikipedia.org/wiki/%E5%9B%BD%E5%BA%86%E8%8A%82")
    ]
}
