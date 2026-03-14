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
            VStack(alignment: .leading, spacing: 8) {
                Text("共同清醒")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(entry.sharedAwakeCount)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                if let first = entry.topCities.first {
                    Text(first)
                        .font(.caption2)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .expanded:
            VStack(alignment: .leading, spacing: 6) {
                Text("共同清醒 \(entry.sharedAwakeCount)")
                    .font(.headline)
                ForEach(entry.topCities.prefix(4), id: \.self) { city in
                    Text(city)
                        .font(.caption2)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }
}
#endif
