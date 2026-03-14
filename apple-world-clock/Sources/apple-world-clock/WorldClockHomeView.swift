#if canImport(SwiftUI)
import SwiftUI

@available(iOS 16.0, macOS 13.0, *)
public struct WorldClockHomeView: View {
    public let snapshots: [CityClockSnapshot]

    public init(snapshots: [CityClockSnapshot]) {
        self.snapshots = snapshots
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("现在共同清醒 \(WorldClockSummary.sharedAwakeCount(snapshots)) 个城市")
                            .font(.headline)
                        if !WorldClockSummary.topSharedAwakeCities(snapshots).isEmpty {
                            Text(WorldClockSummary.topSharedAwakeCities(snapshots).joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.clear)

                ForEach(Array(snapshots.enumerated()), id: \.offset) { _, snapshot in
                    CityClockRowView(
                        city: snapshot.city,
                        dayLabel: snapshot.dayLabel,
                        offsetHours: snapshot.offsetHours,
                        localTimeText: snapshot.localTimeText,
                        suitability: snapshot.suitability,
                        remoteHour: snapshot.remoteHour
                    )
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowSeparator(.visible)
                }
            }
            .listStyle(.plain)
            .navigationTitle("World Clock")
        }
    }
}
#endif
