import Foundation

public enum ContactPlatform: String, Codable, CaseIterable, Equatable, Sendable {
    case discord
    case whatsapp
    case wechat
    case telegram
    case vk
    case instagram

    public var displayName: String {
        switch self {
        case .discord: return "Discord"
        case .whatsapp: return "WhatsApp"
        case .wechat: return "WeChat"
        case .telegram: return "Telegram"
        case .vk: return "VK"
        case .instagram: return "Instagram"
        }
    }

    public var symbolName: String {
        switch self {
        case .discord: return "gamecontroller.fill"
        case .whatsapp: return "phone.fill"
        case .wechat: return "message.fill"
        case .telegram: return "paperplane.fill"
        case .vk: return "person.2.fill"
        case .instagram: return "camera.fill"
        }
    }

    public var targetPlaceholder: String {
        switch self {
        case .discord:
            return "频道或用户名"
        case .whatsapp:
            return "手机号或 wa.me/chat.whatsapp.com 链接"
        case .wechat:
            return "微信号"
        case .telegram:
            return "用户名，如 @team_group"
        case .vk:
            return "用户或群组 ID"
        case .instagram:
            return "用户名或 instagram.com 链接"
        }
    }

    public var appLaunchURL: URL? {
        switch self {
        case .discord:
            return URL(string: "discord://")
        case .whatsapp:
            return URL(string: "whatsapp://")
        case .wechat:
            return URL(string: "weixin://")
        case .telegram:
            return URL(string: "tg://")
        case .vk:
            return URL(string: "vk://")
        case .instagram:
            return URL(string: "instagram://")
        }
    }

    public var quickExamples: [String] {
        switch self {
        case .discord:
            return ["my-server", "design-room", "https://discord.gg/teamroom"]
        case .whatsapp:
            return ["+8613800138000", "https://wa.me/8613800138000", "https://chat.whatsapp.com/ABCDefGhIjK"]
        case .wechat:
            return ["wechat_id_01", "team_group"]
        case .telegram:
            return ["@team_group", "my_friend", "https://t.me/team_group"]
        case .vk:
            return ["id123456", "club98765", "https://vk.com/id123456"]
        case .instagram:
            return ["@your_friend", "your_friend", "https://instagram.com/your_friend"]
        }
    }

    public func normalizedTarget(_ target: String) -> String {
        let trimmed = target.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        switch self {
        case .discord:
            if let invite = Self.extractDiscordInviteCode(from: trimmed) {
                return invite
            }
            if let userID = Self.extractDiscordUserID(from: trimmed) {
                return userID
            }
            if let channelPath = Self.extractDiscordChannelPath(from: trimmed) {
                return channelPath
            }
            return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
        case .telegram:
            if let extracted = Self.extractTelegramUsername(from: trimmed) {
                return extracted
            }
            if let phone = Self.extractDigitsPhone(from: trimmed), phone.count >= 7 {
                return phone
            }
            return trimmed
        case .whatsapp:
            if let group = Self.extractWhatsAppGroupCode(from: trimmed) {
                return "group:\(group)"
            }
            if let waID = Self.extractWhatsAppDirectID(from: trimmed) {
                let digits = waID.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }
                let phone = String(String.UnicodeScalarView(digits))
                if phone.count >= 7 {
                    return "phone:\(phone)"
                }
                return "wa:\(waID)"
            }
            let digits = trimmed.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }
            let phone = String(String.UnicodeScalarView(digits))
            if phone.count >= 7 {
                return "phone:\(phone)"
            }
            if trimmed.hasPrefix("@") {
                return String(trimmed.dropFirst())
            }
            return trimmed
        case .vk:
            if let id = Self.extractVKID(from: trimmed) {
                return id
            }
            return trimmed
        case .instagram:
            if let username = Self.extractInstagramUsername(from: trimmed) {
                return username
            }
            if trimmed.hasPrefix("@") {
                return String(trimmed.dropFirst())
            }
            return trimmed
        default:
            return trimmed
        }
    }

    public func targetValidationError(_ target: String) -> String? {
        let normalized = normalizedTarget(target)
        switch self {
        case .whatsapp:
            return nil
        case .wechat:
            return nil
        case .telegram:
            guard !normalized.isEmpty else { return "目标值不能为空" }
            return normalized.count >= 2 ? nil : "Telegram 标识至少 2 位"
        case .discord:
            return nil
        case .vk:
            return nil
        case .instagram:
            return nil
        }
    }

    public func launchURL(target: String) -> URL? {
        switch self {
        case .discord:
            return URL(string: "discord://")
        case .wechat:
            return URL(string: "weixin://")
        case .vk:
            return URL(string: "vk://")
        case .telegram:
            let username = normalizedTarget(target)
            guard !username.isEmpty else { return URL(string: "tg://") }
            if let phone = Self.extractDigitsPhone(from: username), phone.count >= 7 {
                return URL(string: "tg://resolve?phone=\(phone)")
            }
            let encoded = username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? username
            return URL(string: "tg://resolve?domain=\(encoded)")
        case .whatsapp:
            return URL(string: "whatsapp://")
        case .instagram:
            return URL(string: "instagram://")
        }
    }

    private static func parseURL(from value: String) -> URL? {
        if let direct = URL(string: value), direct.host != nil {
            return direct
        }
        if value.contains("."),
           !value.contains(" "),
           let prefixed = URL(string: "https://\(value)"),
           prefixed.host != nil {
            return prefixed
        }
        return nil
    }

    private static func firstPathComponent(of url: URL) -> String? {
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let first = path.split(separator: "/").first.map(String.init) ?? ""
        return first.isEmpty ? nil : first
    }

    private static func extractDigitsPhone(from value: String) -> String? {
        let digits = value.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }
        let phone = String(String.UnicodeScalarView(digits))
        return phone.isEmpty ? nil : phone
    }

    private static func extractWhatsAppDirectID(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        if host == "wa.me" {
            return firstPathComponent(of: url)
        }
        if host == "api.whatsapp.com",
           let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let queryItems = components.queryItems,
           let phone = queryItems.first(where: { $0.name == "phone" })?.value,
           !phone.isEmpty {
            return phone
        }
        return nil
    }

    private static func extractWhatsAppGroupCode(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "chat.whatsapp.com" else { return nil }
        return firstPathComponent(of: url)
    }

    private static func extractDiscordInviteCode(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else {
            return nil
        }
        if host == "discord.gg" {
            return firstPathComponent(of: url)
        }
        if host == "discord.com" || host == "www.discord.com" {
            let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if path.hasPrefix("invite/") {
                return path.split(separator: "/").dropFirst().first.map(String.init)
            }
        }
        return nil
    }

    private static func extractDiscordUserID(from value: String) -> String? {
        if let digits = extractDigitsPhone(from: value),
           digits.count >= 15,
           digits == value.trimmingCharacters(in: .whitespacesAndNewlines) {
            return digits
        }

        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "discord.com" || host == "www.discord.com" else { return nil }
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if path.hasPrefix("users/") {
            let parts = path.split(separator: "/")
            if parts.count >= 2 {
                return String(parts[1])
            }
        }
        return nil
    }

    private static func extractDiscordChannelPath(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "discord.com" || host == "www.discord.com" else { return nil }

        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard path.hasPrefix("channels/") else { return nil }
        let parts = path.split(separator: "/")
        guard parts.count >= 3 else { return nil }
        return "\(parts[1])/\(parts[2])"
    }

    private static func extractTelegramUsername(from value: String) -> String? {
        guard !value.isEmpty else { return nil }

        if value.hasPrefix("@") {
            let candidate = String(value.dropFirst())
            return candidate.isEmpty ? nil : candidate
        }

        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "t.me" || host == "telegram.me" else { return nil }

        let first = firstPathComponent(of: url) ?? ""
        if first.hasPrefix("@") {
            return String(first.dropFirst())
        }
        return first
    }

    private static func extractVKID(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "vk.com" || host == "www.vk.com" else { return nil }
        return firstPathComponent(of: url)
    }

    private static func extractInstagramUsername(from value: String) -> String? {
        guard let url = parseURL(from: value), let host = url.host?.lowercased() else { return nil }
        guard host == "instagram.com" || host == "www.instagram.com" else { return nil }
        return firstPathComponent(of: url)
    }
}

public struct CityContact: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let label: String
    public let platform: ContactPlatform
    public let target: String
    public let sortOrder: Int

    public init(
        id: UUID = UUID(),
        label: String,
        platform: ContactPlatform,
        target: String,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.label = label
        self.platform = platform
        self.target = target
        self.sortOrder = sortOrder
    }
}

public enum ContactDisplayStyle: String, Codable, Equatable, Sendable {
    case text
    case icon
    case iconAndText
}

public struct CityClock: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let countryNameZh: String
    public let cityNameEn: String
    public let timeZoneID: String
    public let contacts: [CityContact]

    public init(
        id: UUID = UUID(),
        countryNameZh: String,
        cityNameEn: String,
        timeZoneID: String,
        contacts: [CityContact] = []
    ) {
        self.id = id
        self.countryNameZh = countryNameZh
        self.cityNameEn = cityNameEn
        self.timeZoneID = timeZoneID
        self.contacts = contacts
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
    public let contactDisplayStyle: ContactDisplayStyle

    public init(
        localAwake: AwakeWindow = AwakeWindow(startHour: 9, endHour: 1),
        cityDefaultAwake: AwakeWindow = AwakeWindow(startHour: 8, endHour: 23),
        pinnedCityIDs: [UUID] = [],
        timeFontSize: Double = 56,
        contactDisplayStyle: ContactDisplayStyle = .text
    ) {
        self.localAwake = localAwake
        self.cityDefaultAwake = cityDefaultAwake
        self.pinnedCityIDs = pinnedCityIDs
        self.timeFontSize = min(72, max(36, timeFontSize))
        self.contactDisplayStyle = contactDisplayStyle
    }

    private enum CodingKeys: String, CodingKey {
        case localAwake
        case cityDefaultAwake
        case pinnedCityIDs
        case timeFontSize
        case contactDisplayStyle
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
        contactDisplayStyle = try container.decodeIfPresent(ContactDisplayStyle.self, forKey: .contactDisplayStyle) ?? .text
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(localAwake, forKey: .localAwake)
        try container.encode(cityDefaultAwake, forKey: .cityDefaultAwake)
        try container.encode(pinnedCityIDs, forKey: .pinnedCityIDs)
        try container.encode(timeFontSize, forKey: .timeFontSize)
        try container.encode(contactDisplayStyle, forKey: .contactDisplayStyle)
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
        .padding(.vertical, 2)
        .frame(height: 92)
    }

    private var primaryTextColor: Color {
        .primary
    }

    private var metaTextColor: Color {
        .secondary
    }
}
#endif
