import Foundation

public struct CitySearchEntry: Identifiable, Equatable, Sendable {
    public let id: String
    public let countryNameZh: String
    public let cityNameEn: String
    public let timeZoneID: String
    public let aliases: [String]

    public init(countryNameZh: String, cityNameEn: String, timeZoneID: String, aliases: [String] = []) {
        self.countryNameZh = countryNameZh
        self.cityNameEn = cityNameEn
        self.timeZoneID = timeZoneID
        self.aliases = aliases
        self.id = "\(timeZoneID)#\(cityNameEn.lowercased())"
    }

    public var cityClock: CityClock {
        CityClock(countryNameZh: countryNameZh, cityNameEn: cityNameEn, timeZoneID: timeZoneID)
    }
}

public enum CityCatalog {
    public static let common: [CityClock] = [
        CityClock(countryNameZh: "美国", cityNameEn: "New York", timeZoneID: "America/New_York"),
        CityClock(countryNameZh: "美国", cityNameEn: "Los Angeles", timeZoneID: "America/Los_Angeles"),
        CityClock(countryNameZh: "英国", cityNameEn: "London", timeZoneID: "Europe/London"),
        CityClock(countryNameZh: "德国", cityNameEn: "Berlin", timeZoneID: "Europe/Berlin"),
        CityClock(countryNameZh: "法国", cityNameEn: "Paris", timeZoneID: "Europe/Paris"),
        CityClock(countryNameZh: "日本", cityNameEn: "Tokyo", timeZoneID: "Asia/Tokyo"),
        CityClock(countryNameZh: "新加坡", cityNameEn: "Singapore", timeZoneID: "Asia/Singapore"),
        CityClock(countryNameZh: "韩国", cityNameEn: "Seoul", timeZoneID: "Asia/Seoul"),
        CityClock(countryNameZh: "澳大利亚", cityNameEn: "Sydney", timeZoneID: "Australia/Sydney"),
        CityClock(countryNameZh: "阿根廷", cityNameEn: "Buenos Aires", timeZoneID: "America/Argentina/Buenos_Aires")
    ]

    public static let all: [CityClock] = searchEntries.map(\.cityClock)
    public static let allTimeZoneIDs: [String] = TimeZone.knownTimeZoneIdentifiers.sorted()

    public static let searchEntries: [CitySearchEntry] = {
        let base = TimeZone.knownTimeZoneIdentifiers.map { id in
            let city = id.split(separator: "/").last.map(String.init) ?? id
            let cityName = city.replacingOccurrences(of: "_", with: " ")
            let country = countryLabel(for: id)
            return CitySearchEntry(countryNameZh: country, cityNameEn: cityName, timeZoneID: id)
        }

        let aliasEntries = aliasesByTimeZone.flatMap { key, aliases in
            aliases.map { alias in
                CitySearchEntry(
                    countryNameZh: countryLabel(for: key),
                    cityNameEn: alias,
                    timeZoneID: key,
                    aliases: [alias]
                )
            }
        }

        var merged = Dictionary<String, CitySearchEntry>()
        for entry in base + aliasEntries {
            let key = "\(entry.timeZoneID)#\(entry.cityNameEn.lowercased())"
            merged[key] = entry
        }

        return merged.values.sorted { lhs, rhs in
            if lhs.countryNameZh == rhs.countryNameZh {
                return lhs.cityNameEn < rhs.cityNameEn
            }
            return lhs.countryNameZh < rhs.countryNameZh
        }
    }()

    public static func search(_ query: String, excluding existingTimeZoneIDs: Set<String> = []) -> [CitySearchEntry] {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let pool = searchEntries.filter { !existingTimeZoneIDs.contains($0.timeZoneID) }
        guard !normalized.isEmpty else { return pool }

        return pool.filter { entry in
            entry.countryNameZh.localizedCaseInsensitiveContains(normalized)
            || entry.cityNameEn.localizedCaseInsensitiveContains(normalized)
            || entry.timeZoneID.localizedCaseInsensitiveContains(normalized)
            || entry.aliases.contains(where: { $0.localizedCaseInsensitiveContains(normalized) })
        }
    }

    public static func searchTimeZoneIDs(_ query: String) -> [String] {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return allTimeZoneIDs }
        return allTimeZoneIDs.filter { $0.localizedCaseInsensitiveContains(normalized) }
    }

    private static func countryLabel(for timeZoneID: String) -> String {
        let prefix = timeZoneID.split(separator: "/").first.map(String.init) ?? timeZoneID
        switch prefix {
        case "America": return "美洲"
        case "Europe": return "欧洲"
        case "Asia": return "亚洲"
        case "Africa": return "非洲"
        case "Australia": return "澳大利亚"
        case "Pacific": return "太平洋"
        case "Indian": return "印度洋"
        case "Atlantic": return "大西洋"
        default: return prefix
        }
    }

    // Common city aliases that are often searched but not directly present in tz identifiers.
    private static let aliasesByTimeZone: [String: [String]] = [
        "America/Chicago": ["Birmingham", "Montgomery", "Mobile", "Dallas", "Houston", "Memphis"],
        "America/New_York": ["Miami", "Atlanta", "Boston", "Philadelphia", "Detroit"],
        "America/Los_Angeles": ["San Francisco", "San Diego", "Seattle", "Las Vegas"],
        "America/Anchorage": ["Anchorage", "Fairbanks"],
        "America/Juneau": ["Juneau"],
        "America/Phoenix": ["Phoenix"],
        "America/Denver": ["Denver"],
        "Europe/London": ["Manchester", "Birmingham UK", "Edinburgh"],
        "Europe/Paris": ["Lyon", "Marseille"],
        "Europe/Berlin": ["Munich", "Hamburg"],
        "Asia/Tokyo": ["Osaka", "Nagoya"],
        "Asia/Shanghai": ["Beijing", "Shanghai", "Shenzhen", "Guangzhou"],
        "Asia/Seoul": ["Busan"],
        "Australia/Sydney": ["Melbourne", "Canberra", "Brisbane"]
    ]
}
