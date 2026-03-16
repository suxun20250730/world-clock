#if canImport(SwiftUI)
import SwiftUI

@available(iOS 16.0, macOS 13.0, *)
public struct WorldClockWidgetView: View {
    public enum LayoutMode {
        case compact
        case expanded
    }

    public let entry: WorldClockWidgetEntry
    public let mode: LayoutMode

    public init(entry: WorldClockWidgetEntry, mode: LayoutMode = .expanded) {
        self.entry = entry
        self.mode = mode
    }

    public var body: some View {
        switch mode {
        case .compact:
            VStack(alignment: .leading, spacing: 6) {
                Text("共同清醒 \(entry.sharedAwakeCount)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if let first = entry.topCities.first {
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(first.countryNameZh)
                                .font(.caption)
                                .lineLimit(1)
                            Text(first.cityNameEn)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text(first.localTimeText)
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(first.isAwake ? .green : .black)
                    }
                    Text("\(first.dayLabel), \(ClockEngine.offsetLabel(hours: first.offsetHours))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .expanded:
            VStack(alignment: .leading, spacing: 5) {
                Text("共同清醒 \(entry.sharedAwakeCount)")
                    .font(.subheadline)
                ForEach(entry.topCities.prefix(4)) { city in
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(city.countryNameZh)
                                .font(.caption2)
                                .lineLimit(1)
                            Text(city.cityNameEn)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(city.localTimeText)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(city.isAwake ? .green : .black)
                            Text("\(city.dayLabel), \(ClockEngine.offsetLabel(hours: city.offsetHours))")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 1)
                }
                Spacer(minLength: 0)
            }
        }
    }
}
#endif
