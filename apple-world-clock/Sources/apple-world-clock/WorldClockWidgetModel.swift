import Foundation

public struct WorldClockWidgetEntry: Equatable, Sendable {
    public let generatedAt: Date
    public let sharedAwakeCount: Int
    public let topCities: [String]

    public init(generatedAt: Date, sharedAwakeCount: Int, topCities: [String]) {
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
        let cities = WorldClockSummary.topSharedAwakeCities(snapshots, limit: 4)
        return WorldClockWidgetEntry(
            generatedAt: now,
            sharedAwakeCount: WorldClockSummary.sharedAwakeCount(snapshots),
            topCities: cities
        )
    }
}
