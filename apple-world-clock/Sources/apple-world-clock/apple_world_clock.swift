import Foundation

public struct CityClock: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let countryNameZh: String
    public let cityNameEn: String
    public let timeZoneID: String
    public let note: String?

    public init(
        id: UUID = UUID(),
        countryNameZh: String,
        cityNameEn: String,
        timeZoneID: String,
        note: String? = nil
    ) {
        self.id = id
        self.countryNameZh = countryNameZh
        self.cityNameEn = cityNameEn
        self.timeZoneID = timeZoneID
        self.note = note
    }

    public var displayName: String {
        "\(countryNameZh) - \(cityNameEn)"
    }

    public var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneID)
    }
}

public struct AwakeWindow: Codable, Equatable, Sendable {
    public let startHour: Int
    public let endHour: Int

    public init(startHour: Int, endHour: Int) {
        self.startHour = Self.clampedHour(startHour)
        self.endHour = Self.clampedHour(endHour)
    }

    public func contains(hour: Int) -> Bool {
        let normalized = Self.clampedHour(hour)
        if startHour == endHour { return true }
        if startHour < endHour {
            return normalized >= startHour && normalized < endHour
        }
        return normalized >= startHour || normalized < endHour
    }

    private static func clampedHour(_ hour: Int) -> Int {
        let base = hour % 24
        return base >= 0 ? base : base + 24
    }
}

public enum ContactSuitability: String, Equatable, Sendable {
    case best
    case okay
    case avoid
}

public struct WorldClockSettings: Codable, Equatable, Sendable {
    public let localAwake: AwakeWindow
    public let cityDefaultAwake: AwakeWindow
    public let pinnedCityIDs: [UUID]
    public let timeFontSize: Double

    public init(
        localAwake: AwakeWindow = AwakeWindow(startHour: 9, endHour: 1),
        cityDefaultAwake: AwakeWindow = AwakeWindow(startHour: 8, endHour: 23),
        pinnedCityIDs: [UUID] = [],
        timeFontSize: Double = 56
    ) {
        self.localAwake = localAwake
        self.cityDefaultAwake = cityDefaultAwake
        self.pinnedCityIDs = pinnedCityIDs
        self.timeFontSize = min(72, max(36, timeFontSize))
    }

    private enum CodingKeys: String, CodingKey {
        case localAwake
        case cityDefaultAwake
        case pinnedCityIDs
        case timeFontSize
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        localAwake = try container.decodeIfPresent(AwakeWindow.self, forKey: .localAwake)
            ?? AwakeWindow(startHour: 9, endHour: 1)
        cityDefaultAwake = try container.decodeIfPresent(AwakeWindow.self, forKey: .cityDefaultAwake)
            ?? AwakeWindow(startHour: 8, endHour: 23)
        pinnedCityIDs = try container.decodeIfPresent([UUID].self, forKey: .pinnedCityIDs) ?? []
        let savedSize = try container.decodeIfPresent(Double.self, forKey: .timeFontSize) ?? 56
        timeFontSize = min(72, max(36, savedSize))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(localAwake, forKey: .localAwake)
        try container.encode(cityDefaultAwake, forKey: .cityDefaultAwake)
        try container.encode(pinnedCityIDs, forKey: .pinnedCityIDs)
        try container.encode(timeFontSize, forKey: .timeFontSize)
    }
}

public enum ClockEngine {
    public static func offsetLabel(hours: Int) -> String {
        let prefix = hours >= 0 ? "+" : ""
        return "\(prefix)\(hours)HRS"
    }

    public static func dayRelationLabel(
        localNow: Date,
        localTimeZone: TimeZone,
        cityTimeZone: TimeZone,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> String {
        var localCalendar = calendar
        localCalendar.timeZone = localTimeZone
        let localStart = localCalendar.startOfDay(for: localNow)

        let cityOffset = TimeInterval(cityTimeZone.secondsFromGMT(for: localNow))
        let localOffset = TimeInterval(localTimeZone.secondsFromGMT(for: localNow))
        let cityNow = localNow.addingTimeInterval(cityOffset - localOffset)
        let cityStartInLocalCalendar = localCalendar.startOfDay(for: cityNow)

        let distance = localCalendar.dateComponents(
            [.day],
            from: localStart,
            to: cityStartInLocalCalendar
        ).day ?? 0

        switch distance {
        case ..<0:
            return "Yesterday"
        case 0:
            return "Today"
        default:
            return "Tomorrow"
        }
    }

    public static func contactSuitability(
        localHour: Int,
        remoteHour: Int,
        localAwake: AwakeWindow,
        remoteAwake: AwakeWindow
    ) -> ContactSuitability {
        guard localAwake.contains(hour: localHour),
              remoteAwake.contains(hour: remoteHour) else {
            return .avoid
        }
        let boundary = 22
        if localHour >= boundary || remoteHour >= boundary {
            return .okay
        }
        return .best
    }
}

public struct NoteAppLink: Equatable, Sendable {
    public let appName: String
    public let url: URL

    public init(appName: String, url: URL) {
        self.appName = appName
        self.url = url
    }
}

public enum NoteAppRouter {
    public static func detect(from note: String?) -> NoteAppLink? {
        guard let note else { return nil }
        let value = note.lowercased()

        if value.contains("whatsapp") || value.contains("wa") {
            return NoteAppLink(appName: "WhatsApp", url: URL(string: "whatsapp://")!)
        }
        if value.contains("telegram") || value.contains("tg") {
            return NoteAppLink(appName: "Telegram", url: URL(string: "tg://")!)
        }
        if value.contains("instagram") || value.contains("ig") {
            return NoteAppLink(appName: "Instagram", url: URL(string: "instagram://app")!)
        }
        if value.contains("discord") || value.contains("dc") {
            return NoteAppLink(appName: "Discord", url: URL(string: "discord://")!)
        }
        if value.contains("vk") || value.contains("vkontakte") {
            return NoteAppLink(appName: "VK", url: URL(string: "vk://")!)
        }
        return nil
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(iOS 16.0, macOS 13.0, *)
public struct CityClockRowView: View {
    public let city: CityClock
    public let dayLabel: String
    public let offsetHours: Int
    public let localTimeText: String
    public let suitability: ContactSuitability
    public let remoteHour: Int
    public let timeFontSize: Double

    public init(
        city: CityClock,
        dayLabel: String,
        offsetHours: Int,
        localTimeText: String,
        suitability: ContactSuitability,
        remoteHour: Int,
        timeFontSize: Double = 56
    ) {
        self.city = city
        self.dayLabel = dayLabel
        self.offsetHours = offsetHours
        self.localTimeText = localTimeText
        self.suitability = suitability
        self.remoteHour = remoteHour
        self.timeFontSize = timeFontSize
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(dayLabel), \(ClockEngine.offsetLabel(hours: offsetHours))")
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .foregroundStyle(metaTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(city.countryNameZh)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(primaryTextColor)
                Text(city.cityNameEn)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(primaryTextColor)
                if let note = city.note, !note.isEmpty {
                    Text(note)
                    .font(.caption2)
                    .foregroundStyle(.red)
                        .lineLimit(1)
                } else {
                    Text(" ")
                        .font(.caption2)
                        .hidden()
                }
                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity, alignment: .topLeading)
            Spacer()
            Text(localTimeText)
                .font(.system(size: timeFontSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(suitability == .best ? .green : primaryTextColor)
                .frame(minWidth: 148, alignment: .trailing)
                .frame(maxHeight: .infinity, alignment: .center)
        }
        .padding(.vertical, 6)
        .frame(height: 120)
    }

    private var primaryTextColor: Color {
        .primary
    }

    private var metaTextColor: Color {
        .secondary
    }
}
#endif
