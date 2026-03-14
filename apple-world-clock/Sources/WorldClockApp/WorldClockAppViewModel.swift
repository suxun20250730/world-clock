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
            timeFontSize: state.settings.timeFontSize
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
            timeFontSize: timeFontSize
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
            timeFontSize: state.settings.timeFontSize
        )
        state = WorldClockState(cities: state.cities, settings: nextSettings)
        recalculateSnapshots()
        persist()
    }

    func updateCityNote(id: UUID, note: String) {
        let normalized = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = normalized.isEmpty ? nil : normalized
        let nextCities = state.cities.map { city -> CityClock in
            guard city.id == id else { return city }
            return CityClock(
                id: city.id,
                countryNameZh: city.countryNameZh,
                cityNameEn: city.cityNameEn,
                timeZoneID: city.timeZoneID,
                note: value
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
    }
}
