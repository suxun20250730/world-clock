import Foundation

public actor WorldClockStore {
    private let fileURL: URL
    private let cloudKey = "worldclock.state.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? Self.fallbackBaseDirectory()
            self.fileURL = base
                .appendingPathComponent("WorldClockApp", isDirectory: true)
                .appendingPathComponent("state.json", isDirectory: false)
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    public func load() -> WorldClockState {
        let local = loadLocal()
        let cloud = loadCloud()

        switch (local, cloud) {
        case let (lhs?, rhs?):
            return lhs.updatedAt >= rhs.updatedAt ? lhs : rhs
        case let (lhs?, nil):
            return lhs
        case let (nil, rhs?):
            return rhs
        case (nil, nil):
            return WorldClockState(cities: Self.defaultCities)
        }
    }

    public func save(_ state: WorldClockState) throws {
        let next = WorldClockState(
            cities: state.cities,
            settings: state.settings,
            updatedAt: Date()
        )
        try saveLocal(next)
        saveCloud(next)
    }

    private func loadLocal() -> WorldClockState? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }
        do {
            let data = try Data(contentsOf: fileURL)
            return try decoder.decode(WorldClockState.self, from: data)
        } catch {
            return nil
        }
    }

    private func saveLocal(_ state: WorldClockState) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try encoder.encode(state)
        try data.write(to: fileURL, options: .atomic)
    }

    private func loadCloud() -> WorldClockState? {
        guard let data = NSUbiquitousKeyValueStore.default.data(forKey: cloudKey) else {
            return nil
        }
        return try? decoder.decode(WorldClockState.self, from: data)
    }

    private func saveCloud(_ state: WorldClockState) {
        guard let data = try? encoder.encode(state) else { return }
        NSUbiquitousKeyValueStore.default.set(data, forKey: cloudKey)
        NSUbiquitousKeyValueStore.default.synchronize()
    }

    private static let defaultCities: [CityClock] = [
        CityClock(countryNameZh: "美国", cityNameEn: "New York", timeZoneID: "America/New_York"),
        CityClock(countryNameZh: "日本", cityNameEn: "Tokyo", timeZoneID: "Asia/Tokyo"),
        CityClock(countryNameZh: "英国", cityNameEn: "London", timeZoneID: "Europe/London"),
        CityClock(countryNameZh: "阿根廷", cityNameEn: "Buenos Aires", timeZoneID: "America/Argentina/Buenos_Aires")
    ]

    private static func fallbackBaseDirectory() -> URL {
#if os(macOS)
        return FileManager.default.homeDirectoryForCurrentUser
#else
        return FileManager.default.temporaryDirectory
#endif
    }
}
