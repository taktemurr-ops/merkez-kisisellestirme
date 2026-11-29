// Kişiselleştirme – Apple Watch (pilot): telefondaki ana ekran widget
// verisi ("w_prayer", "w_puzzle"; kisisel-motoru home_widget JSON). Saat
// uygulaması ve komplikasyonlar ortak kullanır. iPhone verisi WatchConnectivity
// ile gelir (ios_watch/Runner/WatchBridge.swift), saatte App Group'a yazılır.
import Foundation

let watchAppGroup = "group.com.gamestudio100.kisisel"

struct WatchLine {
    let t: Date
    let big: String
    let small: String
}

struct WatchWidgetData {
    var title = ""
    var sched: [WatchLine] = []

    static func parse(_ raw: String?) -> WatchWidgetData? {
        guard let raw = raw, let data = raw.data(using: .utf8),
              let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        var d = WatchWidgetData()
        d.title = j["title"] as? String ?? ""
        if let arr = j["sched"] as? [[String: Any]] {
            d.sched = arr.map { e in
                WatchLine(t: Date(timeIntervalSince1970: ((e["t"] as? NSNumber)?.doubleValue ?? 0) / 1000),
                          big: e["big"] as? String ?? "", small: e["small"] as? String ?? "")
            }.sorted { $0.t < $1.t }
        }
        return d
    }

    static func load(_ type: String) -> WatchWidgetData? {
        parse(UserDefaults(suiteName: watchAppGroup)?.string(forKey: "w_\(type)"))
    }

    /// [at] anına uyan son satır (yoksa ilk).
    func line(at: Date) -> WatchLine? {
        sched.last(where: { $0.t <= at }) ?? sched.first
    }
}
