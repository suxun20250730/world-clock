import Foundation

public struct WorldClockWidgetCity: Equatable, Sendable, Identifiable {
    public let id: String
    public let countryNameZh: String
    public let cityNameEn: String
    public let localTimeText: String
    public let dayLabel: String
    public let offsetHours: Int
    public let isAwake: Bool

    public init(
        id: String,
        countryNameZh: String,
        cityNameEn: String,
        localTimeText: String,
        dayLabel: String,
        offsetHours: Int,
        isAwake: Bool
    ) {
        self.id = id
        self.countryNameZh = countryNameZh
        self.cityNameEn = cityNameEn
        self.localTimeText = localTimeText
        self.dayLabel = dayLabel
        self.offsetHours = offsetHours
        self.isAwake = isAwake
    }
}

public struct WorldClockWidgetEntry: Equatable, Sendable {
    public let generatedAt: Date
    public let sharedAwakeCount: Int
    public let topCities: [WorldClockWidgetCity]

    public init(generatedAt: Date, sharedAwakeCount: Int, topCities: [WorldClockWidgetCity]) {
        self.generatedAt = generatedAt
        self.sharedAwakeCount = sharedAwakeCount
        self.topCities = topCities
    }
}

public enum WorldClockWidgetBuilder {
    public static func makeEntry(
        snapshots: [CityClockSnapshot],
        now: Date = Date()
    ) -> WorldClockWidgetEntry {
        let cities = snapshots
            .prefix(4)
            .map { snapshot in
                WorldClockWidgetCity(
                    id: snapshot.city.id.uuidString,
                    countryNameZh: snapshot.city.countryNameZh,
                    cityNameEn: snapshot.city.cityNameEn,
                    localTimeText: snapshot.localTimeText,
                    dayLabel: snapshot.dayLabel,
                    offsetHours: snapshot.offsetHours,
                    isAwake: snapshot.suitability != .avoid
                )
            }

        return WorldClockWidgetEntry(
            generatedAt: now,
            sharedAwakeCount: WorldClockSummary.sharedAwakeCount(snapshots),
            topCities: Array(cities)
        )
    }
}
