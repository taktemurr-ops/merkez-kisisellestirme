import SwiftUI
import WatchConnectivity
import WidgetKit

/// iPhone'dan gelen uygulama bağlamını App Group'a yazar, komplikasyonları yeniler.
final class WatchReceiver: NSObject, WCSessionDelegate, ObservableObject {
    static let shared = WatchReceiver()
    @Published var tick = 0

    func start() {
#if DEBUG
        // Simülatör görüntüsü için örnek veri (yalnız hata ayıklama derlemesi).
        if ProcessInfo.processInfo.arguments.contains("-kisiselDemo") { seedDemo() }
#endif
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    private func store(_ ctx: [String: Any]) {
        let d = UserDefaults(suiteName: watchAppGroup)
        for k in ["w_prayer", "w_puzzle"] {
            if let s = ctx[k] as? String { d?.set(s, forKey: k) }
        }
        WidgetCenter.shared.reloadAllTimelines()
        DispatchQueue.main.async { self.tick += 1 }
    }

#if DEBUG
    private func seedDemo() {
        let ms = { (d: Date) in Int(d.timeIntervalSince1970 * 1000) }
        let now = Date()
        func json(_ o: [String: Any]) -> String {
            String(data: try! JSONSerialization.data(withJSONObject: o), encoding: .utf8)!
        }
        store([
            "w_prayer": json(["title": "İstanbul · Kıble 151°",
                              "sched": [["t": ms(now.addingTimeInterval(-1800)), "big": "İkindi 15:04",
                                         "small": "Akşam 17:21 · 1 sa 47 dk"]]]),
            "w_puzzle": json(["title": "Günün bulmacası",
                              "sched": [["t": ms(now.addingTimeInterval(-60)), "big": "7 4 _ 1",
                                         "small": "Seri: 12 gün"]]]),
        ])
    }
#endif

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        if !session.receivedApplicationContext.isEmpty { store(session.receivedApplicationContext) }
    }

    func session(_ session: WCSession, didReceiveApplicationContext ctx: [String: Any]) {
        store(ctx)
    }
}

struct WatchHome: View {
    @ObservedObject var rx = WatchReceiver.shared

    var body: some View {
        let now = Date()
        let prayer = WatchWidgetData.load("prayer")
        let puzzle = WatchWidgetData.load("puzzle")
        ScrollView {
            VStack(spacing: 6) {
                if let p = prayer, let l = p.line(at: now) {
                    Text(p.title).font(.footnote).foregroundColor(.secondary)
                    Text(l.big).font(.system(size: 36, weight: .bold, design: .rounded))
                    Text(l.small).font(.footnote).foregroundColor(.teal).multilineTextAlignment(.center)
                }
                if let z = puzzle, let l = z.line(at: now) {
                    Text(z.title).font(.footnote).foregroundColor(.secondary).padding(.top, 8)
                    Text(l.big).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(.yellow)
                    Text(l.small).font(.footnote)
                }
                if prayer == nil && puzzle == nil {
                    Text("empty_hint").font(.footnote).multilineTextAlignment(.center)
                }
            }
            .id(rx.tick)
        }
    }
}

@main
struct KisiselWatchApp: App {
    init() { WatchReceiver.shared.start() }
    var body: some Scene {
        WindowGroup { WatchHome() }
    }
}
