import Foundation

public struct CityContactPreview: Equatable, Sendable {
    public let visibleContacts: [CityContact]
    public let overflowCount: Int

    public init(visibleContacts: [CityContact], overflowCount: Int) {
        self.visibleContacts = visibleContacts
        self.overflowCount = overflowCount
    }

    public static func make(from contacts: [CityContact], limit: Int = 2) -> CityContactPreview {
        let safeLimit = max(0, limit)
        let sorted = contacts.sorted { lhs, rhs in
            if lhs.sortOrder == rhs.sortOrder {
                return lhs.label < rhs.label
            }
            return lhs.sortOrder < rhs.sortOrder
        }
        let visible = Array(sorted.prefix(safeLimit))
        return CityContactPreview(
            visibleContacts: visible,
            overflowCount: max(0, sorted.count - visible.count)
        )
    }
}

public struct CityClockSnapshot: Equatable, Sendable {
    public let city: CityClock
    public let dayLabel: String
    public let offsetHours: Int
    public let localTimeText: String
    public let suitability: ContactSuitability
    public let remoteHour: Int

    public init(
        city: CityClock,
        dayLabel: String,
        offsetHours: Int,
        localTimeText: String,
        suitability: ContactSuitability,
        remoteHour: Int
    ) {
        self.city = city
        self.dayLabel = dayLabel
        self.offsetHours = offsetHours
        self.localTimeText = localTimeText
        self.suitability = suitability
        self.remoteHour = remoteHour
    }
}

public struct WorldClockState: Codable, Equatable, Sendable {
    public let cities: [CityClock]
    public let settings: WorldClockSettings
    public let updatedAt: Date

    public init(
        cities: [CityClock] = [],
        settings: WorldClockSettings = WorldClockSettings(),
        updatedAt: Date = Date()
    ) {
        self.cities = cities
        self.settings = settings
        self.updatedAt = updatedAt
    }
}

public enum WorldClockSnapshotBuilder {
    public static func build(
        cities: [CityClock],
        settings: WorldClockSettings,
        now: Date = Date(),
        localTimeZone: TimeZone = .current,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> [CityClockSnapshot] {
        cities.compactMap { city in
            guard let cityTimeZone = city.timeZone else { return nil }

            let localHour = hour(now, in: localTimeZone, calendar: calendar)
            let remoteHour = hour(now, in: cityTimeZone, calendar: calendar)
            let offset = hourOffset(now, from: localTimeZone, to: cityTimeZone)

            return CityClockSnapshot(
                city: city,
                dayLabel: ClockEngine.dayRelationLabel(
                    localNow: now,
                    localTimeZone: localTimeZone,
                    cityTimeZone: cityTimeZone,
                    calendar: calendar
                ),
                offsetHours: offset,
                localTimeText: timeString(now, in: cityTimeZone, calendar: calendar),
                suitability: ClockEngine.contactSuitability(
                    localHour: localHour,
                    remoteHour: remoteHour,
                    localAwake: settings.localAwake,
                    remoteAwake: settings.cityDefaultAwake
                ),
                remoteHour: remoteHour
            )
        }
    }

    private static func hour(_ date: Date, in timeZone: TimeZone, calendar: Calendar) -> Int {
        var cal = calendar
        cal.timeZone = timeZone
        return cal.component(.hour, from: date)
    }

    private static func hourOffset(_ date: Date, from local: TimeZone, to remote: TimeZone) -> Int {
        let localOffset = local.secondsFromGMT(for: date)
        let remoteOffset = remote.secondsFromGMT(for: date)
        return Int((remoteOffset - localOffset) / 3600)
    }

    private static func timeString(_ date: Date, in timeZone: TimeZone, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

public enum WorldClockSummary {
    public static func sharedAwakeCount(_ snapshots: [CityClockSnapshot]) -> Int {
        snapshots.filter { $0.suitability != .avoid }.count
    }

    public static func topSharedAwakeCities(
        _ snapshots: [CityClockSnapshot],
        limit: Int = 3
    ) -> [String] {
        snapshots
            .filter { $0.suitability != .avoid }
            .prefix(limit)
            .map { $0.city.displayName }
    }
}
