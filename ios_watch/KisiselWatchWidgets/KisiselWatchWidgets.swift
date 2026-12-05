// Apple Watch komplikasyonları (WidgetKit, watchOS 9+): sıradaki namaz vakti
// ve günün bulmacası. Veri App Group'tan (saat uygulaması yazar) okunur.
import SwiftUI
import WidgetKit

struct WatchEntry: TimelineEntry {
    let date: Date
    let data: WatchWidgetData?
}

struct WatchProvider: TimelineProvider {
    let type: String
    func placeholder(in context: Context) -> WatchEntry { WatchEntry(date: Date(), data: nil) }
    func getSnapshot(in context: Context, completion: @escaping (WatchEntry) -> Void) {
        completion(WatchEntry(date: Date(), data: WatchWidgetData.load(type)))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchEntry>) -> Void) {
        let now = Date()
        let data = WatchWidgetData.load(type)
        // Çizelgedeki her değişim anına bir giriş: telefon bağlı olmasa da vakit ilerler.
        let changes = (data?.sched ?? []).map { $0.t }.filter { $0 > now }.prefix(24)
        let entries = [WatchEntry(date: now, data: data)] + changes.map { WatchEntry(date: $0, data: data) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 3600))))
    }
}

struct WatchComplicationView: View {
    @Environment(\.widgetFamily) var family
    let type: String
    let entry: WatchEntry

    var body: some View {
        let l = entry.data?.line(at: entry.date)
        let big = l?.big ?? "…"
        let small = l?.small ?? ""
        switch family {
        case .accessoryInline:
            Text(small.isEmpty ? big : "\(big) · \(small)")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Text(type == "puzzle" ? big.replacingOccurrences(of: " ", with: "") : big)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .padding(2)
            }
#if os(watchOS)
        case .accessoryCorner:
            Text(big).font(.system(size: 14, weight: .bold, design: .rounded))
                .widgetLabel { Text(small) }
#endif
        default:
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.data?.title ?? "").font(.caption2).foregroundColor(.secondary).lineLimit(1)
                Text(big).font(.system(size: 20, weight: .bold, design: .rounded)).lineLimit(1)
                Text(small).font(.caption2).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension View {
    /// watchOS 10+: komplikasyon arka planı sistemin (saydam) arka planıdır.
    @ViewBuilder
    func clearWidgetBackground() -> some View {
        if #available(watchOS 10.0, *) {
            containerBackground(.clear, for: .widget)
        } else {
            self
        }
    }
}

// WidgetKit `Widget` protokolü parametresiz `init()` ister.
protocol ComplicationKind { static var type: String { get } }
enum PrayerComplication: ComplicationKind { static let type = "prayer" }
enum PuzzleComplication: ComplicationKind { static let type = "puzzle" }

struct WatchComplication<K: ComplicationKind>: Widget {
    init() {}

    var body: some WidgetConfiguration {
        let type = K.type
        let name: String = "w_" + type
        return StaticConfiguration(kind: "KisiselWatch." + type, provider: WatchProvider(type: type)) { entry in
            WatchComplicationView(type: type, entry: entry).clearWidgetBackground()
        }
        .configurationDisplayName(LocalizedStringKey(name))
        .supportedFamilies(Self.families)
    }

    private static var families: [WidgetFamily] {
#if os(watchOS)
        [.accessoryRectangular, .accessoryInline, .accessoryCircular, .accessoryCorner]
#else
        [.accessoryRectangular, .accessoryInline, .accessoryCircular]
#endif
    }
}

@main
struct KisiselWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        WatchComplication<PrayerComplication>()
        WatchComplication<PuzzleComplication>()
    }
}
