import Foundation

public enum TimeZoneOffsetFormatter {
    public static func hourOffsetToken(hours: Int) -> String {
        let prefix = hours >= 0 ? "+" : ""
        return "\(prefix)\(hours)HRS"
    }

    public static func beijingRelativeOffsetLabel(
        for timeZone: TimeZone,
        now: Date = Date(),
        beijingTimeZone: TimeZone = TimeZone(identifier: "Asia/Shanghai")!
    ) -> String {
        let delta = (timeZone.secondsFromGMT(for: now) - beijingTimeZone.secondsFromGMT(for: now)) / 3600
        let prefix = delta >= 0 ? "+" : ""
        return "北京时间 \(prefix)\(delta)"
    }

    public static func timeZoneID(relativeToBeijingHours delta: Int) -> String? {
        let targetSeconds = (8 + delta) * 3600
        let candidates = TimeZone.knownTimeZoneIdentifiers.filter { id in
            guard let zone = TimeZone(identifier: id) else { return false }
            return zone.secondsFromGMT(for: Date()) == targetSeconds
        }
        guard !candidates.isEmpty else { return nil }
        return candidates.sorted { lhs, rhs in
            scoreTimeZoneID(lhs) < scoreTimeZoneID(rhs)
        }.first
    }

    public static func parseBeijingRelativeHours(_ raw: String) -> Int? {
        var normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .replacingOccurrences(of: "HOURS", with: "")
            .replacingOccurrences(of: "HOUR", with: "")
            .replacingOccurrences(of: "HRS", with: "")
            .replacingOccurrences(of: "HR", with: "")
            .replacingOccurrences(of: "小时", with: "")
            .replacingOccurrences(of: " ", with: "")

        if normalized.hasPrefix("+") {
            normalized.removeFirst()
        }
        return Int(normalized)
    }

    private static func scoreTimeZoneID(_ id: String) -> Int {
        if id.hasPrefix("Etc/") { return 3 }
        if id.hasPrefix("GMT") || id.hasPrefix("UTC") { return 2 }
        if id.contains("/") { return 0 }
        return 1
    }
}
