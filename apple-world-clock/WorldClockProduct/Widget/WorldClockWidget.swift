import WidgetKit
import SwiftUI
import apple_world_clock

extension WorldClockWidgetEntry: @retroactive TimelineEntry {
    public var date: Date { generatedAt }
}

private struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WorldClockWidgetEntry {
        WorldClockWidgetEntry(
            generatedAt: Date(),
            sharedAwakeCount: 3,
            topCities: ["美国 - New York", "日本 - Tokyo", "英国 - London"]
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (WorldClockWidgetEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WorldClockWidgetEntry>) -> Void) {
        let entry = currentEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func currentEntry() -> WorldClockWidgetEntry {
        let store = WorldClockStore()
        let semaphore = DispatchSemaphore(value: 0)
        var state = WorldClockState()
        Task {
            state = await store.load()
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 2.0)
        let snapshots = WorldClockSnapshotBuilder.build(cities: state.cities, settings: state.settings)
        return WorldClockWidgetBuilder.makeEntry(snapshots: snapshots)
    }
}

struct WorldClockWidget: Widget {
    let kind: String = "WorldClockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            widgetContent(entry: entry)
        }
        .configurationDisplayName("共同清醒")
        .description("显示当前共同清醒城市数量与推荐城市。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }

    @ViewBuilder
    private func widgetContent(entry: WorldClockWidgetEntry) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            WidgetSizedEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        } else {
            WidgetSizedEntryView(entry: entry)
                .padding(12)
        }
    }
}

private struct WidgetSizedEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WorldClockWidgetEntry

    var body: some View {
        WorldClockWidgetView(
            entry: entry,
            mode: family == .systemSmall ? .compact : .expanded
        )
    }
}
