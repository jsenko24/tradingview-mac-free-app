import AppKit
import Network
import ServiceManagement
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var activity: NSObjectProtocol?
    private let network = NWPathMonitor()

    var shell: Shell? {
        (NSApp.keyWindow?.windowController as? Shell) ?? (NSApp.mainWindow?.windowController as? Shell) ?? Shell.all.first { $0.main }
    }
    var page: Page? { shell?.current }

    func applicationDidFinishLaunching(_ n: Notification) {
        buildMenu()
        Notifier.shared.app = self
        Notifier.shared.start()
        // Bez usypiania aplikacji w tle. Sam Mac może normalnie zasnąć.
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Alerty TradingView")
        network.pathUpdateHandler = { p in
            guard p.status == .satisfied else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Page.all.forEach { $0.retryIfFailed() } }
        }
        network.start(queue: .global(qos: .utility))
        let s = Shell()
        darkThemeOnce {
            WKWebsiteDataStore.default().httpCookieStore.getAllCookies { c in
                #if SELFTEST
                SelfTest.run(s, cookies: c)
                #else
                s.start(signedIn: Shell.hasSession(c))
                s.showWindow(nil)
                NSApp.activate(ignoringOtherApps: true)
                Notifier.shared.ask()
                #endif
            }
        }
    }

    /// Przy pierwszym uruchomieniu włącza ciemny motyw tak samo, jak robi to strona (ciasteczko „theme”).
    /// Potem decyduje przełącznik motywu na stronie.
    private func darkThemeOnce(_ go: @escaping () -> Void) {
        guard !defaults.bool(forKey: "darkSet"), let c = HTTPCookie(properties: [
            .domain: ".tradingview.com", .path: "/", .name: "theme", .value: "dark", .secure: "TRUE",
            .expires: Date(timeIntervalSinceNow: 300 * 86400)]) else { return go() }
        WKWebsiteDataStore.default().httpCookieStore.setCookie(c) { defaults.set(true, forKey: "darkSet"); go() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { false }
    func applicationSupportsSecureRestorableState(_ a: NSApplication) -> Bool { true }
    func applicationDidBecomeActive(_ n: Notification) { Notifier.shared.clearBadge() }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows v: Bool) -> Bool { if !v { bringBack(nil) }; return true }

    func bringBack(_ p: Page?) {
        guard let s = p?.shell ?? Shell.all.first(where: { $0.main }) else { return }
        if s.window?.isMiniaturized == true { s.window?.deminiaturize(nil) }
        if let p, p.shell === s { s.select(p) }
        s.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func notificationClicked(pageID: String?, page: String?) {
        let p = Page.all.first { $0.id == page && !$0.popup }
        bringBack(p)
        guard let pageID, pageID.range(of: "^n[0-9]+$", options: .regularExpression) != nil else { return }
        p?.web.evaluateJavaScript("window.__tvw && __tvw.click('\(pageID)')")
    }

    // MARK: Menu

    @objc func newTab(_ s: Any?) { bringBack(page); shell?.newTab() }
    @objc func newWindow(_ s: Any?) { let n = Shell(); n.newTab(); n.showWindow(nil) }
    @objc func closeTab(_ s: Any?) {
        if NSApp.keyWindow?.windowController is Shell, let p = page { shell?.closeTab(p) } else { NSApp.keyWindow?.performClose(nil) }
    }
    @objc func goHome(_ s: Any?) { bringBack(page); page?.open(homeURL) }
    @objc func reload(_ s: Any?) { page?.reloadOrRetry() }
    @objc func back(_ s: Any?) { page?.web.goBack() }
    @objc func forward(_ s: Any?) { page?.web.goForward() }
    @objc func nextTab(_ s: Any?) { shell?.step(1) }
    @objc func prevTab(_ s: Any?) { shell?.step(-1) }
    @objc func pickTab(_ i: NSMenuItem) { if let s = shell, !s.pages.isEmpty { s.select(i.tag == 9 ? s.pages.last! : s.pages[min(i.tag, s.pages.count) - 1]) } }
    @objc func zoomIn(_ s: Any?) { if let p = page { p.setZoom(p.web.pageZoom + 0.1) } }
    @objc func zoomOut(_ s: Any?) { if let p = page { p.setZoom(p.web.pageZoom - 0.1) } }
    @objc func zoomReset(_ s: Any?) { page?.setZoom(1) }
    @objc func onTop(_ s: Any?) { if let w = shell?.window { w.level = w.level == .floating ? .normal : .floating } }
    @objc func testNotification(_ s: Any?) { Notifier.shared.test() }
    @objc func enterAsGuest(_ s: Any?) { Shell.guest = true; shell?.enterCharts(keeping: nil); page?.open(newTabURL) }
    @objc func toggleLogin(_ s: Any?) {
        let me = SMAppService.mainApp
        do { if me.status == .enabled { try me.unregister() } else { try me.register() } }
        catch { NSAlert(error: error).runModal() }
        if me.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    func validateMenuItem(_ i: NSMenuItem) -> Bool {
        let login = shell?.isLogin ?? true
        switch i.action {
        case #selector(back(_:)): return page?.web.canGoBack ?? false
        case #selector(forward(_:)): return page?.web.canGoForward ?? false
        case #selector(newTab(_:)), #selector(newWindow(_:)), #selector(goHome(_:)): return !login
        case #selector(enterAsGuest(_:)): return login
        case #selector(onTop(_:)): i.state = shell?.window?.level == .floating ? .on : .off; return true
        case #selector(toggleLogin(_:)): i.state = SMAppService.mainApp.status == .enabled ? .on : .off; return true
        default: return true
        }
    }

    private func item(_ t: String, _ a: Selector?, _ k: String = "", _ mods: NSEvent.ModifierFlags = .command, mine: Bool = false) -> NSMenuItem {
        let i = NSMenuItem(title: t, action: a, keyEquivalent: k)
        i.keyEquivalentModifierMask = mods
        if mine { i.target = self }
        return i
    }

    /// Menu pod „…” na pasku kart.
    func moreMenu() -> NSMenu {
        let m = NSMenu()
        [item("Nowa karta", #selector(newTab(_:)), "t", mine: true), item("Nowe okno", #selector(newWindow(_:)), "n", mine: true), .separator(),
         item("Mój wykres", #selector(goHome(_:)), "h", [.command, .shift], mine: true), item("Odśwież", #selector(reload(_:)), "r", mine: true),
         item("Zawsze na wierzchu", #selector(onTop(_:)), mine: true), .separator(),
         item("Wyślij testowe powiadomienie", #selector(testNotification(_:)), mine: true),
         item("Uruchamiaj po zalogowaniu do Maca", #selector(toggleLogin(_:)), mine: true)].forEach(m.addItem)
        return m
    }

    private func buildMenu() {
        let bar = NSMenu()
        func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let m = NSMenu(title: title), top = NSMenuItem()
            items.forEach(m.addItem); top.submenu = m; bar.addItem(top); return m
        }
        _ = menu(appName, [
            item("O aplikacji \(appName)", #selector(NSApplication.orderFrontStandardAboutPanel(_:))), .separator(),
            item("Uruchamiaj po zalogowaniu do Maca", #selector(toggleLogin(_:)), mine: true),
            item("Wyślij testowe powiadomienie", #selector(testNotification(_:)), mine: true), .separator(),
            item("Ukryj \(appName)", #selector(NSApplication.hide(_:)), "h"),
            item("Ukryj pozostałe", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Pokaż wszystkie", #selector(NSApplication.unhideAllApplications(_:))), .separator(),
            item("Zakończ \(appName)", #selector(NSApplication.terminate(_:)), "q")])
        _ = menu("Plik", [
            item("Nowa karta", #selector(newTab(_:)), "t", mine: true),
            item("Nowe okno", #selector(newWindow(_:)), "n", mine: true), .separator(),
            item("Zamknij kartę", #selector(closeTab(_:)), "w", mine: true),
            item("Zamknij okno", #selector(NSWindow.performClose(_:)), "w", [.command, .shift])])
        _ = menu("Edycja", [
            item("Cofnij", Selector(("undo:")), "z"), item("Ponów", Selector(("redo:")), "z", [.command, .shift]), .separator(),
            item("Wytnij", #selector(NSText.cut(_:)), "x"), item("Kopiuj", #selector(NSText.copy(_:)), "c"),
            item("Wklej", #selector(NSText.paste(_:)), "v"), item("Zaznacz wszystko", #selector(NSText.selectAll(_:)), "a")])
        _ = menu("Widok", [
            item("Mój wykres", #selector(goHome(_:)), "h", [.command, .shift], mine: true),
            item("Odśwież", #selector(reload(_:)), "r", mine: true),
            item("Wstecz", #selector(back(_:)), "[", mine: true), item("Dalej", #selector(forward(_:)), "]", mine: true),
            item("Wejdź bez logowania", #selector(enterAsGuest(_:)), mine: true), .separator(),
            item("Powiększ", #selector(zoomIn(_:)), "+", mine: true), item("Pomniejsz", #selector(zoomOut(_:)), "-", mine: true),
            item("Rzeczywisty rozmiar", #selector(zoomReset(_:)), "0", mine: true), .separator(),
            item("Pełny ekran", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control])])
        let tabs = (1...9).map { n -> NSMenuItem in
            let i = item(n == 9 ? "Ostatnia karta" : "Karta \(n)", #selector(pickTab(_:)), "\(n)", mine: true); i.tag = n; return i
        }
        NSApp.windowsMenu = menu("Okno", [
            item("Zminimalizuj", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Powiększ okno", #selector(NSWindow.performZoom(_:))),
            item("Zawsze na wierzchu", #selector(onTop(_:)), mine: true), .separator(),
            item("Następna karta", #selector(nextTab(_:)), "\t", .control, mine: true),
            item("Poprzednia karta", #selector(prevTab(_:)), "\t", [.control, .shift], mine: true)] + tabs)
        NSApp.mainMenu = bar
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
#if SELFTEST
app.setActivationPolicy(.accessory)      // test nie zaśmieca Docka
#else
app.setActivationPolicy(.regular)
#endif
app.appearance = NSAppearance(named: .darkAqua)
app.run()
