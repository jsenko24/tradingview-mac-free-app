import AppKit
import WebKit

/// Widok strony bez przeglądarkowych pozycji w menu pod prawym przyciskiem.
final class AppWebView: WKWebView {
    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        let drop = ["Reload", "GoBack", "GoForward", "OpenLinkInNewWindow", "OpenFrameInNewWindow", "OpenImageInNewWindow", "DownloadLinkedFile", "InspectElement", "SearchWeb"]
        menu.items.removeAll { i in drop.contains { i.identifier?.rawValue == "WKMenuItemIdentifier" + $0 } }
        while menu.items.first?.isSeparatorItem == true { menu.removeItem(at: 0) }
        while menu.items.last?.isSeparatorItem == true { menu.removeItem(at: menu.items.count - 1) }
    }
}

final class Bridge: NSObject, WKScriptMessageHandler {
    static let shared = Bridge()
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        guard isTradingView(m.frameInfo.securityOrigin.host), let d = m.body as? [String: Any] else { return }
        let page = Page.all.first { $0.web === m.webView }
        let s = { (k: String) in String((d[k] as? String ?? "").prefix(600)) }
        switch s("type") {
        case "alert":
            let name = s("name"), msg = s("message"), sym = s("symbol")
            let body = msg.isEmpty ? name : msg
            let key = s("id").isEmpty ? "a:\(sym)|\(body)|\(Int(Date().timeIntervalSince1970 / 5))" : "fire:" + s("id")
            Notifier.shared.show(key: key, title: sym.isEmpty ? "Alert TradingView" : "Alert: \(sym)",
                                 subtitle: msg.isEmpty || msg == name ? "" : name,
                                 body: body.isEmpty ? "Alert został uruchomiony" : body,
                                 sound: !(d["pageSound"] as? Bool ?? false), info: ["page": page?.id ?? ""])
        case "notification":
            Notifier.shared.show(key: UUID().uuidString, title: s("title"), body: s("body"),
                                 sound: !(d["silent"] as? Bool ?? false), info: ["pageID": s("id"), "page": page?.id ?? ""])
        case "permission": Notifier.shared.ask()
        case "auth": if let page { page.shell?.authReported(d["ok"] as? Bool ?? false, by: page) }
        case "ready": page?.ready = true; page.map { $0.shell?.pageReady($0) }
        case "symbol": if let page { Shell.syncSymbol(s("symbol"), from: page) }
        case "logo": page?.loadLogo(s("url"))
        default: break
        }
    }
}

/// Jedna karta albo okienko logowania: strona TradingView i cała jej obsługa.
final class Page: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    static var all: [Page] = []
    let id = UUID().uuidString
    let web: AppWebView
    let popup: Bool
    weak var shell: Shell?
    var popupWindow: NSWindow?
    var title = ""
    var logo: NSImage?
    var link = 0            // kolor łączenia symboli, 0 = brak
    var ready = false
    private var logoURL = ""
    private var watch: [NSKeyValueObservation] = []
    private var failedURL: URL?
    private var crashes: [Date] = []
    private var files: [ObjectIdentifier: URL] = [:]

    static func makeConfig() -> WKWebViewConfiguration {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .default()
        let safari = Bundle(path: "/Applications/Safari.app")?.infoDictionary?["CFBundleShortVersionString"] as? String ?? "26.0"
        c.applicationNameForUserAgent = "Version/\(safari) Safari/605.1.15"
        c.mediaTypesRequiringUserActionForPlayback = []          // dźwięki alertów bez klikania
        c.preferences.isElementFullscreenEnabled = true
        c.preferences.javaScriptCanOpenWindowsAutomatically = true
        c.preferences.inactiveSchedulingPolicy = .none           // działa też przy zamkniętym oknie
        let js = try! String(contentsOf: Bundle.main.url(forResource: "bridge", withExtension: "js")!, encoding: .utf8)
        c.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.add(Bridge.shared, name: "tvw")
        return c
    }

    init(config: WKWebViewConfiguration? = nil, popup: Bool = false) {
        self.popup = popup
        web = AppWebView(frame: NSRect(x: 0, y: 0, width: 1200, height: 760), configuration: config ?? Page.makeConfig())
        super.init()
        web.navigationDelegate = self
        web.uiDelegate = self
        web.underPageBackgroundColor = .black
        if !popup {
            let z = defaults.double(forKey: "zoom")
            if z >= 0.5, z <= 3 { web.pageZoom = z }
        }
        watch.append(web.observe(\.title) { [weak self] v, _ in
            guard let self, let t = v.title, !t.isEmpty else { return }
            self.title = t
            self.popupWindow?.title = t
            self.shell?.pageChanged(self)
        })
        watch.append(web.observe(\.url) { [weak self] _, _ in self.map { $0.shell?.urlChanged($0) } })
        Page.all.append(self)
    }

    func close() {
        watch.removeAll()
        web.stopLoading()
        web.removeFromSuperview()
        Page.all.removeAll { $0 === self }
    }

    func open(_ u: URL) { failedURL = nil; ready = false; web.load(URLRequest(url: u)) }
    func reloadOrRetry() { if let u = failedURL { open(u) } else if web.url == nil { open(homeURL) } else { web.reload() } }
    func retryIfFailed() { if let u = failedURL { open(u) } }
    var address: URL? { failedURL ?? web.url }
    func setZoom(_ z: CGFloat) { web.pageZoom = min(3, max(0.5, z)); defaults.set(Double(web.pageZoom), forKey: "zoom") }

    func loadLogo(_ s: String) {
        guard s != logoURL else { return }
        logoURL = s
        guard let u = URL(string: s), u.scheme == "https", isTradingView(u.host) else { logo = nil; shell?.pageChanged(self); return }
        URLSession.shared.dataTask(with: u) { [weak self] d, _, _ in
            guard let d, let i = NSImage(data: d) else { return }
            DispatchQueue.main.async { if let self, self.logoURL == s { self.logo = i; self.shell?.pageChanged(self) } }
        }.resume()
    }

    private var window: NSWindow? { popupWindow ?? shell?.window }

    // MARK: Nawigacja

    func webView(_ v: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler done: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url else { return done(.allow) }
        if a.shouldPerformDownload { return done(.download) }
        let scheme = u.scheme?.lowercased() ?? ""
        if !["http", "https", "about", "blob", "data", "javascript"].contains(scheme) {
            if a.navigationType == .linkActivated, ["mailto", "tel"].contains(scheme) { NSWorkspace.shared.open(u) }
            return done(.cancel)
        }
        if scheme.hasPrefix("http"), a.targetFrame?.isMainFrame ?? false, !popup, a.navigationType == .linkActivated, !isTradingView(u.host), !isSignIn(u) {
            NSWorkspace.shared.open(u)
            return done(.cancel)
        }
        done(.allow)
    }

    func webView(_ v: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler done: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) {
        let attachment = (r.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition")?.lowercased().hasPrefix("attachment") ?? false
        done(attachment || (r.isForMainFrame && !r.canShowMIMEType) ? .download : .allow)
    }

    func webView(_ v: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
        let e = e as NSError
        if (e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled) || (e.domain == "WebKitErrorDomain" && e.code == 102) { return }
        failedURL = (e.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? v.url ?? homeURL
        let why = [NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed].contains(e.code)
            ? "Mac nie ma teraz połączenia z internetem albo strona jest niedostępna." : "Strona nie odpowiedziała prawidłowo (kod \(e.code))."
        v.loadHTMLString("""
        <!doctype html><meta charset=utf-8><title>Brak połączenia</title><style>
        body{background:#000;color:#fff;font:15px -apple-system;display:grid;place-content:center;height:90vh;text-align:center;gap:6px}h1{font-size:22px;margin:0}p{margin:0;opacity:.7}</style>
        <h1>Nie udało się połączyć z TradingView</h1><p>\(why)</p><p>Połączę się sam, gdy wróci internet. Możesz też nacisnąć ⌘R.</p>
        """, baseURL: nil)
        ready = true
        shell?.pageReady(self)
    }

    func webView(_ v: WKWebView, didFinish n: WKNavigation!) { if isTradingView(v.url?.host) { failedURL = nil } }

    func webViewWebContentProcessDidTerminate(_ v: WKWebView) {
        crashes = crashes.filter { $0.timeIntervalSinceNow > -60 } + [Date()]
        DispatchQueue.main.asyncAfter(deadline: .now() + (crashes.count > 3 ? 30 : 0.5)) { [weak self] in self?.reloadOrRetry() }
    }

    // MARK: Nowe karty i okienka logowania

    func webView(_ v: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        let u = a.request.url
        let blank = u == nil || u!.absoluteString.isEmpty || u!.scheme == "about"
        if let u, !blank, !isTradingView(u.host), !isSignIn(u) {
            if ["http", "https"].contains(u.scheme ?? "") { NSWorkspace.shared.open(u) }
            return nil
        }
        if f.width != nil || f.height != nil || blank || isSignIn(u!) || shell?.isLogin != false {
            let p = Page(config: c, popup: true)
            let size = NSSize(width: max(480, f.width?.doubleValue ?? 560), height: max(420, f.height?.doubleValue ?? 720))
            let w = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.title = appName
            w.tabbingMode = .disallowed
            w.contentView = p.web
            w.delegate = p
            p.popupWindow = w
            w.center()
            w.makeKeyAndOrderFront(nil)
            return p.web
        }
        let p = Page(config: c)
        shell?.add(p, select: true)
        return p.web
    }

    func webViewDidClose(_ v: WKWebView) { if let w = popupWindow { w.close() } else { shell?.closeTab(self) } }

    // MARK: Okienka strony

    private func panel(_ text: String, cancel: Bool, field: NSTextField? = nil, _ done: @escaping (Bool) -> Void) {
        let a = NSAlert()
        a.messageText = appName
        a.informativeText = text
        a.addButton(withTitle: "OK")
        if cancel { a.addButton(withTitle: "Anuluj") }
        if let field { a.accessoryView = field; a.window.initialFirstResponder = field }
        if let w = window, w.isVisible { a.beginSheetModal(for: w) { done($0 == .alertFirstButtonReturn) } }
        else { done(a.runModal() == .alertFirstButtonReturn) }
    }
    func webView(_ v: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor () -> Void) {
        panel(m, cancel: false) { _ in done() }
    }
    func webView(_ v: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor (Bool) -> Void) {
        panel(m, cancel: true) { done($0) }
    }
    func webView(_ v: WKWebView, runJavaScriptTextInputPanelWithPrompt m: String, defaultText t: String?, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor (String?) -> Void) {
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = t ?? ""
        panel(m, cancel: true, field: field) { done($0 ? field.stringValue : nil) }
    }
    func webView(_ v: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor ([URL]?) -> Void) {
        let o = NSOpenPanel()
        o.allowsMultipleSelection = p.allowsMultipleSelection
        o.canChooseDirectories = p.allowsDirectories
        o.begin { done($0 == .OK ? o.urls : nil) }
    }
    func webView(_ v: WKWebView, requestMediaCapturePermissionFor o: WKSecurityOrigin, initiatedByFrame f: WKFrameInfo, type: WKMediaCaptureType, decisionHandler done: @escaping @MainActor (WKPermissionDecision) -> Void) {
        done(isTradingView(o.host) ? .prompt : .deny)
    }

    // MARK: Pobieranie

    func webView(_ v: WKWebView, navigationAction a: WKNavigationAction, didBecome d: WKDownload) { d.delegate = self }
    func webView(_ v: WKWebView, navigationResponse r: WKNavigationResponse, didBecome d: WKDownload) { d.delegate = self }

    func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename name: String, completionHandler done: @escaping @MainActor (URL?) -> Void) {
        let dir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        let safe = (name as NSString).lastPathComponent
        let base = (safe as NSString).deletingPathExtension, ext = (safe as NSString).pathExtension
        var u = dir.appendingPathComponent(safe), i = 1
        while FileManager.default.fileExists(atPath: u.path) {
            u = dir.appendingPathComponent(ext.isEmpty ? "\(base) (\(i))" : "\(base) (\(i)).\(ext)"); i += 1
        }
        files[ObjectIdentifier(d)] = u
        done(u)
    }
    func downloadDidFinish(_ d: WKDownload) {
        guard let u = files.removeValue(forKey: ObjectIdentifier(d)) else { return }
        DistributedNotificationCenter.default().post(name: .init("com.apple.DownloadFileFinished"), object: u.path)
    }
    func download(_ d: WKDownload, didFailWithError e: Error, resumeData: Data?) {
        files.removeValue(forKey: ObjectIdentifier(d))
        if (e as NSError).code != NSURLErrorCancelled { panel("Nie udało się pobrać pliku.", cancel: false) { _ in } }
    }
}

extension Page: NSWindowDelegate {
    func windowWillClose(_ n: Notification) { popupWindow = nil; close() }
}
