import AppKit
import UserNotifications

// MARK: - Powiadomienia

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()
    private let center = UNUserNotificationCenter.current()
    private var seen = Set<String>()
    private(set) var log: [[String: String]] = []
    private var unread = 0
    weak var app: AppDelegate?

    func start() { center.delegate = self }

    func ask() {
        #if !SELFTEST
        center.requestAuthorization(options: [.alert, .sound, .badge]) { ok, e in
            // Zapis ułatwia sprawdzenie, czemu macOS nie pokazuje powiadomień.
            defaults.set(ok ? "zgoda" : "brak zgody \(e.map { "\($0 as NSError)" } ?? "")", forKey: "notifyStatus")
        }
        #endif
    }

    /// Zwraca false, gdy to powtórka tego samego alertu.
    @discardableResult
    func show(key: String, title: String, subtitle: String = "", body: String, sound: Bool, info: [String: String] = [:]) -> Bool {
        guard seen.insert(key).inserted else { return false }
        if seen.count > 2000 { seen = [key] }
        log.append(["title": title, "subtitle": subtitle, "body": body])
        if log.count > 100 { log.removeFirst() }
        let c = UNMutableNotificationContent()
        c.title = title; c.subtitle = subtitle; c.body = body; c.userInfo = info
        if sound { c.sound = .default }
        #if !SELFTEST
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)) { e in
            if let e { NSLog("Powiadomienie: \(e.localizedDescription)") }
        }
        #endif
        if !NSApp.isActive { unread += 1; NSApp.dockTile.badgeLabel = "\(unread)" }
        return true
    }

    func clearBadge() { unread = 0; NSApp.dockTile.badgeLabel = nil }

    func test() {
        center.getNotificationSettings { s in
            DispatchQueue.main.async {
                switch s.authorizationStatus {
                case .denied: self.explainDenied()
                case .notDetermined:
                    self.center.requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
                        DispatchQueue.main.async { ok ? self.sendTest() : self.explainDenied() }
                    }
                default: self.sendTest()
                }
            }
        }
    }

    private func sendTest() {
        show(key: UUID().uuidString, title: "Alert: GOLD", body: "To jest próba. Powiadomienia działają.", sound: true, info: ["test": "1"])
    }

    private func explainDenied() {
        let a = NSAlert()
        a.messageText = "Powiadomienia są wyłączone"
        a.informativeText = "Włącz je w Ustawieniach systemowych: Powiadomienia, potem \(appName)."
        a.addButton(withTitle: "Otwórz Ustawienia"); a.addButton(withTitle: "Anuluj")
        if a.runModal() == .alertFirstButtonReturn {
            let id = Bundle.main.bundleIdentifier ?? ""
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)")!)
        }
    }

    // Gdy patrzysz na wykres, strona sama pokazuje dymek, więc baner byłby drugi raz tym samym.
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        let test = n.request.content.userInfo["test"] != nil
        DispatchQueue.main.async {
            let watching = NSApp.isActive && NSApp.keyWindow?.isVisible == true
            done(watching && !test ? [.list] : [.banner, .list, .sound])
        }
    }

    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse,
                                withCompletionHandler done: @escaping () -> Void) {
        let info = r.notification.request.content.userInfo
        DispatchQueue.main.async {
            self.app?.notificationClicked(pageID: info["pageID"] as? String, page: info["page"] as? String)
            done()
        }
    }
}

