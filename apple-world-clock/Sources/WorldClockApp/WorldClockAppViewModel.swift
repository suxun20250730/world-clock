import Foundation
import apple_world_clock

@MainActor
final class WorldClockAppViewModel: ObservableObject {
    @Published private(set) var state = WorldClockState()
    @Published var snapshots: [CityClockSnapshot] = []
    @Published var isPresentingAddSheet = false
    @Published var localAwakeStart = 9
    @Published var localAwakeEnd = 1
    @Published var cityAwakeStart = 8
    @Published var cityAwakeEnd = 23
    @Published var timeFontSize: Double = 56
    @Published var contactDisplayStyle: ContactDisplayStyle = .text

    private let store = WorldClockStore()

    func load() async {
        state = await store.load()
        syncSettingsToUI()
        recalculateSnapshots()
    }

    func addCity(_ city: CityClock) {
        guard !state.cities.contains(where: {
            $0.timeZoneID == city.timeZoneID && $0.cityNameEn == city.cityNameEn
        }) else { return }
        state = WorldClockState(cities: state.cities + [city], settings: state.settings)
        recalculateSnapshots()
        persist()
    }

    func removeCity(id: UUID) {
        let nextPinned = state.settings.pinnedCityIDs.filter { $0 != id }
        let nextSettings = WorldClockSettings(
            localAwake: state.settings.localAwake,
            cityDefaultAwake: state.settings.cityDefaultAwake,
            pinnedCityIDs: nextPinned,
            timeFontSize: state.settings.timeFontSize,
            contactDisplayStyle: state.settings.contactDisplayStyle
        )
        state = WorldClockState(
            cities: state.cities.filter { $0.id != id },
            settings: nextSettings
        )
        recalculateSnapshots()
        persist()
    }

    func applyAwakeSettings() {
        let settings = WorldClockSettings(
            localAwake: AwakeWindow(startHour: localAwakeStart, endHour: localAwakeEnd),
            cityDefaultAwake: AwakeWindow(startHour: cityAwakeStart, endHour: cityAwakeEnd),
            pinnedCityIDs: state.settings.pinnedCityIDs,
            timeFontSize: timeFontSize,
            contactDisplayStyle: contactDisplayStyle
        )
        state = WorldClockState(cities: state.cities, settings: settings)
        recalculateSnapshots()
        persist()
    }

    func isPinned(_ cityID: UUID) -> Bool {
        state.settings.pinnedCityIDs.contains(cityID)
    }

    func togglePin(_ cityID: UUID) {
        var nextPinned = state.settings.pinnedCityIDs
        if let index = nextPinned.firstIndex(of: cityID) {
            nextPinned.remove(at: index)
        } else {
            nextPinned.append(cityID)
        }
        let nextSettings = WorldClockSettings(
            localAwake: state.settings.localAwake,
            cityDefaultAwake: state.settings.cityDefaultAwake,
            pinnedCityIDs: nextPinned,
            timeFontSize: state.settings.timeFontSize,
            contactDisplayStyle: state.settings.contactDisplayStyle
        )
        state = WorldClockState(cities: state.cities, settings: nextSettings)
        recalculateSnapshots()
        persist()
    }

    func addContact(
        to cityID: UUID,
        label: String,
        platform: ContactPlatform,
        target: String
    ) {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedTarget = platform.normalizedTarget(target)
        guard !trimmedLabel.isEmpty,
              platform.targetValidationError(normalizedTarget) == nil else { return }

        let nextCities = state.cities.map { city -> CityClock in
            guard city.id == cityID else { return city }
            let nextContacts = city.contacts + [
                CityContact(
                    label: trimmedLabel,
                    platform: platform,
                    target: normalizedTarget,
                    sortOrder: city.contacts.count
                )
            ]
            return CityClock(
                id: city.id,
                countryNameZh: city.countryNameZh,
                cityNameEn: city.cityNameEn,
                timeZoneID: city.timeZoneID,
                contacts: nextContacts
            )
        }
        state = WorldClockState(cities: nextCities, settings: state.settings)
        recalculateSnapshots()
        persist()
    }

    func removeContact(cityID: UUID, contactID: UUID) {
        let nextCities = state.cities.map { city -> CityClock in
            guard city.id == cityID else { return city }
            let nextContacts = city.contacts
                .filter { $0.id != contactID }
                .enumerated()
                .map { index, contact in
                    CityContact(
                        id: contact.id,
                        label: contact.label,
                        platform: contact.platform,
                        target: contact.target,
                        sortOrder: index
                    )
                }
            return CityClock(
                id: city.id,
                countryNameZh: city.countryNameZh,
                cityNameEn: city.cityNameEn,
                timeZoneID: city.timeZoneID,
                contacts: nextContacts
            )
        }
        state = WorldClockState(cities: nextCities, settings: state.settings)
        recalculateSnapshots()
        persist()
    }

    func moveCities(from source: IndexSet, to destination: Int) {
        var next = state.cities
        next.move(fromOffsets: source, toOffset: destination)
        state = WorldClockState(cities: next, settings: state.settings)
        recalculateSnapshots()
        persist()
    }

    func city(id: UUID) -> CityClock? {
        state.cities.first { $0.id == id }
    }

    func recentTargets(
        for platform: ContactPlatform,
        excludingCityID: UUID? = nil,
        limit: Int = 6
    ) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for city in state.cities.reversed() {
            if let excludingCityID, city.id == excludingCityID {
                continue
            }
            for contact in city.contacts.reversed() where contact.platform == platform {
                let value = contact.target.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !value.isEmpty, !seen.contains(value) else { continue }
                seen.insert(value)
                result.append(value)
                if result.count >= limit {
                    return result
                }
            }
        }

        return result
    }

    func refreshNow() {
        recalculateSnapshots()
    }

    private func recalculateSnapshots() {
        snapshots = WorldClockSnapshotBuilder.build(
            cities: state.cities,
            settings: state.settings,
            now: Date()
        )
    }

    private func persist() {
        Task {
            try? await store.save(state)
        }
    }

    private func syncSettingsToUI() {
        localAwakeStart = state.settings.localAwake.startHour
        localAwakeEnd = state.settings.localAwake.endHour
        cityAwakeStart = state.settings.cityDefaultAwake.startHour
        cityAwakeEnd = state.settings.cityDefaultAwake.endHour
        timeFontSize = state.settings.timeFontSize
        contactDisplayStyle = state.settings.contactDisplayStyle
    }
}
