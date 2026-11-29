// iPhone → Apple Watch köprüsü (yalnız saat pilotu açık derlemelerde eklenir;
// bkz. tool/add_watch.rb). Ana ekran widget verisi (App Group, "w_prayer",
// "w_puzzle") değişince saate WatchConnectivity uygulama bağlamı olarak gider.
// Saat eşli değilse ya da saat uygulaması kurulu değilse hiçbir şey yapmaz.
import Foundation
import WatchConnectivity

final class WatchBridge: NSObject, WCSessionDelegate {
    static let shared = WatchBridge()
    private let group = "group.com.gamestudio100.kisisel"
    private var last: [String: String] = [:]

    func start() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        NotificationCenter.default.addObserver(self, selector: #selector(changed),
                                               name: UserDefaults.didChangeNotification, object: nil)
    }

    @objc private func changed() { push() }

    private func push() {
        let s = WCSession.default
        guard s.activationState == .activated, s.isPaired, s.isWatchAppInstalled,
              let d = UserDefaults(suiteName: group) else { return }
        var ctx: [String: String] = [:]
        for k in ["w_prayer", "w_puzzle"] {
            if let v = d.string(forKey: k) { ctx[k] = v }
        }
        if ctx.isEmpty || ctx == last { return }
        last = ctx
        try? s.updateApplicationContext(ctx)
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.push() }
    }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
