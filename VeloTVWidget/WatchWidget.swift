import SwiftUI
import WidgetKit

/// Resume the last title, or open a channel, from the Home Screen.
struct WatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WatchWidget", provider: WatchProvider(storage: .shared())) { entry in
            WatchWidgetView(entry: entry).environment(\.accentChoice, entry.snapshot.accent)
        }
        .configurationDisplayName("Keep watching")
        .description("Resume what you were watching or open a channel.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
