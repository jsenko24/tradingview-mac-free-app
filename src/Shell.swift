import AppKit
import WebKit

let linkColors: [(String, NSColor)] = [("Brak", .clear), ("Niebieski", rgb(0x2962FF)), ("Zielony", rgb(0x4CAF50)), ("Pomarańczowy", rgb(0xFF9800)), ("Fioletowy", rgb(0x9C27B0)), ("Czerwony", rgb(0xF23645))]

/// Pusty obszar, za który przesuwa się okno.
class DragView: NSView {
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) {
        if e.clickCount == 2 { window?.performZoom(nil) } else { window?.performDrag(with: e) }
    }
}

final class IconButton: NSButton {
    private var hover = false { didSet { layer?.backgroundColor = hover ? rgb(0x3A3C44).cgColor : nil } }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    init(_ symbol: String, _ label: String, size: CGFloat, target: AnyObject, action: Selector) {
        super.init(frame: .zero)
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?.withSymbolConfiguration(.init(pointSize: size, weight: .medium))
        isBordered = false; imagePosition = .imageOnly; contentTintColor = rgb(0x9598A1)
        toolTip = label; setAccessibilityLabel(label)
        self.target = target; self.action = action
        wantsLayer = true; layer?.cornerRadius = 5
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func mouseEntered(with e: NSEvent) { hover = true }
    override func mouseExited(with e: NSEvent) { hover = false }
}

final class TabView: NSView {
    unowned let page: Page
    unowned let strip: TabStrip
    private let label = NSTextField(labelWithString: ""), icon = NSImageView(), line = NSView()
    private var closeButton: IconButton!
    private var downX: CGFloat = 0, dragging = false
    var selected = false { didSet { style() } }

    init(_ p: Page, _ s: TabStrip) {
        page = p; strip = s
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        label.lineBreakMode = .byTruncatingTail
        label.maximumNumberOfLines = 1
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.wantsLayer = true; icon.layer?.cornerRadius = 9; icon.layer?.masksToBounds = true
        line.wantsLayer = true; line.layer?.cornerRadius = 1.5
        closeButton = IconButton("xmark", "Zamknij kartę", size: 9, target: self, action: #selector(closeMe))
        [icon, label, line, closeButton].forEach(addSubview)
        setAccessibilityElement(true); setAccessibilityRole(.radioButton)
        update()
    }
    required init?(coder: NSCoder) { fatalError() }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func accessibilityPerformPress() -> Bool { page.shell?.select(page); return true }
    @objc private func closeMe() { page.shell?.closeTab(page) }

    private func style() {
        layer?.backgroundColor = selected ? NSColor.black.cgColor : NSColor.clear.cgColor
        label.alphaValue = selected ? 1 : 0.7
    }

    func update() {
        label.attributedStringValue = TabView.pretty(page.title.isEmpty ? "Nowa karta" : page.title)
        icon.image = page.logo
        line.layer?.backgroundColor = linkColors[page.link].1.cgColor
        toolTip = page.title
        setAccessibilityLabel(page.title.isEmpty ? "Nowa karta" : page.title)
        needsLayout = true
    }

    /// „GOLD 3 623,55 ▲ +0.69% Układ”: symbol biały, zmiana w kolorze, nazwa układu szara.
    static func pretty(_ t: String) -> NSAttributedString {
        let f = NSFont.systemFont(ofSize: 12.5, weight: .medium), bold = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
        let out = NSMutableAttributedString(string: t, attributes: [.font: f, .foregroundColor: rgb(0xD1D4DC)])
        let ns = t as NSString
        guard let m = try! NSRegularExpression(pattern: "^(\\S+)\\s.*?([▲▼])\\s*([+\\-−]?[\\d.,]+%)(.*)$").firstMatch(in: t, range: NSRange(location: 0, length: ns.length)) else { return out }
        out.addAttributes([.font: bold, .foregroundColor: NSColor.white], range: m.range(at: 1))
        let up = ns.substring(with: m.range(at: 2)) == "▲"
        [2, 3].forEach { out.addAttribute(.foregroundColor, value: up ? rgb(0x22AB94) : rgb(0xF7525F), range: m.range(at: $0)) }
        out.addAttribute(.foregroundColor, value: rgb(0x868993), range: m.range(at: 4))
        return out
    }

    override func layout() {
        super.layout()
        let h = bounds.height, w = bounds.width
        icon.frame = NSRect(x: 10, y: (h - 18) / 2, width: 18, height: 18)
        let x: CGFloat = page.logo == nil ? 12 : 34
        icon.isHidden = page.logo == nil
        closeButton.frame = NSRect(x: w - 26, y: (h - 18) / 2, width: 18, height: 18)
        label.sizeToFit()
        label.frame = NSRect(x: x, y: (h - label.frame.height) / 2, width: max(0, w - x - 30), height: label.frame.height)
        line.frame = NSRect(x: 10, y: 0, width: w - 20, height: 3)
    }

    override func mouseDown(with e: NSEvent) { downX = convert(e.locationInWindow, from: nil).x; dragging = false; page.shell?.select(page) }
    override func mouseDragged(with e: NSEvent) {
        let x = strip.convert(e.locationInWindow, from: nil).x
        if !dragging, abs(convert(e.locationInWindow, from: nil).x - downX) < 6 { return }
        dragging = true
        strip.drag(self, to: x - downX)
    }
    override func mouseUp(with e: NSEvent) { if dragging { dragging = false; strip.needsLayout = true } }
    override func otherMouseDown(with e: NSEvent) { if e.buttonNumber == 2 { closeMe() } }

    override func menu(for e: NSEvent) -> NSMenu? {
        let m = NSMenu()
        let sync = NSMenuItem(title: "Połącz symbol z kartami", action: nil, keyEquivalent: ""), sub = NSMenu()
        for (i, c) in linkColors.enumerated() {
            let it = NSMenuItem(title: c.0, action: #selector(setLink(_:)), keyEquivalent: "")
            it.target = self; it.tag = i; it.state = page.link == i ? .on : .off
            if i > 0 { it.image = NSImage(size: NSSize(width: 12, height: 12), flipped: false) { r in c.1.setFill(); NSBezierPath(ovalIn: r).fill(); return true } }
            sub.addItem(it)
        }
        sync.submenu = sub
        m.addItem(sync); m.addItem(.separator())
        for (t, s) in [("Przenieś do nowego okna", #selector(detach)), ("Odśwież", #selector(reload)), ("Zamknij kartę", #selector(closeMe))] {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: ""); i.target = self; m.addItem(i)
        }
        return m
    }
    @objc private func setLink(_ i: NSMenuItem) { page.link = i.tag; update(); page.shell?.save(); Shell.joinGroup(page) }
    @objc private func detach() { page.shell?.detach(page) }
    @objc private func reload() { page.reloadOrRetry() }
}

final class TabStrip: DragView {
    unowned let shell: Shell
    var tabs: [TabView] = []
    private var plus: IconButton!, more: IconButton!
    init(_ s: Shell) {
        shell = s
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = rgb(0x1E1F24).cgColor
        plus = IconButton("plus", "Nowa karta", size: 13, target: self, action: #selector(add))
        more = IconButton("ellipsis", "Więcej", size: 13, target: self, action: #selector(showMore))
        addSubview(plus); addSubview(more)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func add() { shell.newTab() }
    @objc private func showMore() {
        let m = (NSApp.delegate as! AppDelegate).moreMenu()
        m.popUp(positioning: nil, at: NSPoint(x: more.frame.minX, y: more.frame.minY - 4), in: self)
    }
    func rebuild() {
        tabs.forEach { $0.removeFromSuperview() }
        tabs = shell.pages.map { p in tabs.first { $0.page === p } ?? TabView(p, self) }
        tabs.forEach { addSubview($0); $0.selected = $0.page === shell.current }
        needsLayout = true
    }
    private var left: CGFloat { window?.styleMask.contains(.fullScreen) == true ? 10 : 84 }
    private var tabWidth: CGFloat { min(270, max(70, (bounds.width - left - 90) / CGFloat(max(1, tabs.count)))) }
    override func layout() {
        super.layout()
        let h = bounds.height
        for (i, t) in tabs.enumerated() { t.frame = NSRect(x: left + CGFloat(i) * tabWidth, y: 0, width: tabWidth, height: h - 5) }
        plus.frame = NSRect(x: left + CGFloat(tabs.count) * tabWidth + 8, y: (h - 24) / 2, width: 24, height: 24)
        more.frame = NSRect(x: bounds.width - 36, y: (h - 24) / 2, width: 24, height: 24)
    }
    func drag(_ t: TabView, to x: CGFloat) {
        guard tabs.count > 1, let from = tabs.firstIndex(where: { $0 === t }) else { return }
        t.frame.origin.x = min(max(left, x), left + CGFloat(tabs.count - 1) * tabWidth)
        let to = min(tabs.count - 1, max(0, Int(((t.frame.midX - left) / tabWidth).rounded(.down))))
        guard to != from else { return }
        tabs.remove(at: from); tabs.insert(t, at: to)
        shell.pages = tabs.map(\.page)
        for (i, o) in tabs.enumerated() where o !== t { o.animator().frame.origin.x = left + CGFloat(i) * tabWidth }
        shell.save()
    }
}

/// Czarny ekran z logo, który zakrywa ładowanie i płynnie znika.
final class Splash: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        let i = NSImageView(image: NSImage(contentsOf: Bundle.main.url(forResource: "logo", withExtension: "png")!)!)
        i.imageScaling = .scaleProportionallyUpOrDown
        i.frame = NSRect(x: frame.midX - 48, y: frame.midY - 36, width: 96, height: 72)
        i.autoresizingMask = [.minXMargin, .maxXMargin, .minYMargin, .maxYMargin]
        i.wantsLayer = true
        addSubview(i)
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = 1; a.toValue = 0.35; a.duration = 0.8; a.autoreverses = true; a.repeatCount = .infinity
        i.layer?.add(a, forKey: "pulse")
        autoresizingMask = [.width, .height]
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// Okno aplikacji: pasek kart i strony pod nim, albo sam ekran logowania.
final class Shell: NSWindowController, NSWindowDelegate, WKHTTPCookieStoreObserver {
    static var all: [Shell] = []
    static var guest = false
    var pages: [Page] = []
    private(set) var current: Page?
    private(set) var isLogin = false
    private(set) var strip: TabStrip!
    private let dragBar = DragView(), content = NSView()
    private(set) var splash: Splash?
    private var checking = false
    private static var firstWindow = true
    let main: Bool

    init() {
        main = Shell.firstWindow
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let w = NSWindow(contentRect: screen.insetBy(dx: screen.width * 0.03, dy: screen.height * 0.03),
                         styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init(window: w)
        w.isReleasedWhenClosed = false
        w.isRestorable = false
        w.title = appName
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.titlebarSeparatorStyle = .none
        w.toolbar = NSToolbar()                 // wyższy pasek, przyciski okna równo z kartami
        w.toolbarStyle = .unifiedCompact
        w.backgroundColor = .black
        w.tabbingMode = .disallowed
        w.minSize = NSSize(width: 860, height: 560)
        w.collectionBehavior = [.fullScreenPrimary]
        w.delegate = self
        strip = TabStrip(self)
        dragBar.wantsLayer = true
        dragBar.layer?.backgroundColor = rgb(0x1E1F24).cgColor
        let name = NSTextField(labelWithString: appName)
        name.font = .systemFont(ofSize: 13, weight: .semibold); name.textColor = rgb(0xD1D4DC)
        name.translatesAutoresizingMaskIntoConstraints = false
        dragBar.addSubview(name)
        NSLayoutConstraint.activate([name.centerXAnchor.constraint(equalTo: dragBar.centerXAnchor), name.centerYAnchor.constraint(equalTo: dragBar.centerYAnchor)])
        let root = NSView()
        root.wantsLayer = true
        [content, strip, dragBar].forEach(root.addSubview)
        w.contentView = root
        if main { Shell.firstWindow = false; w.setFrameAutosaveName("Okno") }
        else if let f = Shell.all.last?.window?.frame { w.setFrame(f.offsetBy(dx: 28, dy: -28), display: false) }
        Shell.all.append(self)
        if main { WKWebsiteDataStore.default().httpCookieStore.add(self) }
        layoutViews()
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Układ

    private func layoutViews() {
        guard let w = window, let root = w.contentView else { return }
        let full = w.styleMask.contains(.fullScreen)
        let bar = full ? 38 : max(28, root.bounds.height - w.contentLayoutRect.height)
                strip.isHidden = isLogin
        dragBar.isHidden = !isLogin || full
        strip.frame = NSRect(x: 0, y: root.bounds.height - bar, width: root.bounds.width, height: bar)
        dragBar.frame = strip.frame
        content.frame = NSRect(x: 0, y: 0, width: root.bounds.width, height: root.bounds.height - (isLogin && full ? 0 : bar))
        pages.forEach { $0.web.frame = content.bounds }
        strip.needsLayout = true
    }
    func windowDidResize(_ n: Notification) { layoutViews() }
    func windowDidEnterFullScreen(_ n: Notification) { layoutViews() }
    func windowDidExitFullScreen(_ n: Notification) { layoutViews() }
    func window(_ w: NSWindow, willUseFullScreenPresentationOptions o: NSApplication.PresentationOptions = []) -> NSApplication.PresentationOptions { [.fullScreen, .autoHideMenuBar, .autoHideToolbar, .autoHideDock] }

    // MARK: Karty

    func add(_ p: Page, select s: Bool) {
        p.shell = self
        let i = current.flatMap { c in pages.firstIndex { $0 === c } }.map { $0 + 1 } ?? pages.count
        pages.insert(p, at: i)
        p.web.frame = content.bounds
        p.web.isHidden = true
        content.addSubview(p.web)
        if s || current == nil { select(p) } else { strip.rebuild() }
        save()
    }
    func select(_ p: Page) {
        guard current !== p || p.web.isHidden else { return }
        current?.web.isHidden = true
        current = p
        p.web.isHidden = false
        window?.makeFirstResponder(p.web)
        window?.title = p.title.isEmpty ? appName : p.title
        strip.rebuild()
        save()
    }
    func newTab() { let p = Page(); add(p, select: true); p.open(newTabURL) }
    func closeTab(_ p: Page) {
        if pages.count == 1 { window?.performClose(nil); return }      // ostatnia karta zostaje w tle
        guard let i = pages.firstIndex(where: { $0 === p }) else { return }
        pages.remove(at: i)
        if current === p { current = nil; select(pages[min(i, pages.count - 1)]) }
        p.close()
        strip.rebuild()
        save()
    }
    func step(_ d: Int) {
        guard let c = current, let i = pages.firstIndex(where: { $0 === c }) else { return }
        select(pages[(i + d + pages.count) % pages.count])
    }
    func detach(_ p: Page) {
        guard pages.count > 1, let i = pages.firstIndex(where: { $0 === p }) else { return }
        pages.remove(at: i)
        if current === p { current = nil; select(pages[min(i, pages.count - 1)]) }
        p.web.removeFromSuperview()
        let s = Shell()
        s.add(p, select: true)
        s.showWindow(nil)
        strip.rebuild(); save()
    }
    func pageChanged(_ p: Page) {
        strip.tabs.first { $0.page === p }?.update()
        if p === current { window?.title = p.title }
    }
    func urlChanged(_ p: Page) {
        if isLogin, isChart(p.web.url) { enterCharts(keeping: p) }
        save()
    }

    /// Karty wracają po ponownym uruchomieniu.
    func save() {
        guard main, !isLogin else { return }
        let list = pages.compactMap { p in p.address.flatMap { isTradingView($0.host) ? ["url": $0.absoluteString, "link": "\(p.link)"] : nil } }
        guard !list.isEmpty else { return }
        defaults.set(list, forKey: "tabs")
        defaults.set(pages.firstIndex { $0 === current } ?? 0, forKey: "tabIndex")
    }

    // MARK: Łączenie symboli

    static func syncSymbol(_ s: String, from p: Page) {
        guard p.link > 0, !s.isEmpty else { return }
        for o in Page.all where o !== p && o.link == p.link { o.applySymbol(s) }
    }
    static func joinGroup(_ p: Page) {
        guard p.link > 0, let o = Page.all.first(where: { $0 !== p && $0.link == p.link }) else { return }
        o.web.evaluateJavaScript("window.__tvw ? __tvw.symbol() : null") { v, _ in if let s = v as? String { p.applySymbol(s) } }
    }

    // MARK: Logowanie i przejście

    func start(signedIn: Bool) {
        if signedIn || Shell.guest { showSplash(); restoreTabs() } else { showLogin() }
    }
    private func restoreTabs() {
        let list = (defaults.array(forKey: "tabs") as? [[String: String]] ?? []).compactMap { d -> (URL, Int)? in
            guard let u = d["url"].flatMap(URL.init(string:)), isTradingView(u.host), !u.path.hasPrefix("/accounts/") else { return nil }
            return (u, min(linkColors.count - 1, max(0, Int(d["link"] ?? "") ?? 0)))
        }
        let index = defaults.integer(forKey: "tabIndex")
        for (u, l) in list.isEmpty ? [(homeURL, 0)] : Array(list.prefix(12)) {
            let p = Page(); p.link = l
            current = pages.last ?? current
            add(p, select: false); p.open(u)
        }
        pages.forEach { $0.web.isHidden = true }
        current = nil
        select(pages[min(max(0, index), pages.count - 1)])
    }

    func showLogin() {
        guard !isLogin else { return }
        isLogin = true
        let old = pages
        pages = []; current = nil
        let p = Page()
        add(p, select: true)
        old.forEach { $0.close() }
        layoutViews()
        showSplash()
        p.open(loginURL)
    }

    /// Z logowania do wykresu: logo na czarnym tle, a pod nim ładuje się wykres.
    func enterCharts(keeping p: Page?) {
        guard isLogin else { return }
        isLogin = false
        showSplash()
        layoutViews()
        if let p { p.ready = false } else { current?.open(homeURL) }
        strip.rebuild()
        save()
    }

    func showSplash() {
        guard splash == nil, let root = window?.contentView else { return }
        let s = Splash(frame: root.bounds)
        root.addSubview(s)
        splash = s
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self, weak s] in if let s, self?.splash === s { self?.hideSplash() } }
    }
    private func hideSplash() {
        guard let s = splash else { return }
        splash = nil
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.45; s.animator().alphaValue = 0 }) { s.removeFromSuperview() }
    }
    func pageReady(_ p: Page) { if p === current { hideSplash() } }

    func authReported(_ ok: Bool, by p: Page) {
        if ok, isLogin { enterCharts(keeping: isChart(p.web.url) ? p : nil) }
        // Wylogowanie albo wygasła sesja: wraca ekran logowania.
        if !ok, !isLogin, !Shell.guest {
            Shell.all.filter { !$0.main }.forEach { $0.window?.close() }
            Shell.all.first { $0.main }?.showLogin()
        }
    }

    static func hasSession(_ cookies: [HTTPCookie]) -> Bool {
        cookies.contains { $0.name == "sessionid" && !$0.value.isEmpty && isTradingView($0.domain.trimmingCharacters(in: ["."])) }
    }

    /// Gdy strona zaloguje bez przejścia dalej, po chwili sprawdzam to sam.
    func cookiesDidChange(in store: WKHTTPCookieStore) {
        guard isLogin, !checking else { return }
        store.getAllCookies { [weak self] c in
            guard let self, self.isLogin, !self.checking, Shell.hasSession(c) else { return }
            self.checking = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                guard self.isLogin, let web = self.current?.web else { self.checking = false; return }
                web.callAsyncJavaScript("const r=await fetch('/',{credentials:'include'});return /<html[^>]*\\sclass=\"[^\"]*\\bis-authenticated\\b/.test(await r.text())", arguments: [:], in: nil, in: .defaultClient) { r in
                    self.checking = false
                    if case .success(let v) = r, v as? Bool == true { self.enterCharts(keeping: nil) }
                }
            }
        }
    }

    // MARK: Zamykanie

    func windowShouldClose(_ w: NSWindow) -> Bool {
        if !main { return true }
        // Główne okno tylko się chowa, żeby alerty dalej przychodziły.
        if w.styleMask.contains(.fullScreen) {
            w.toggleFullScreen(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { w.orderOut(nil) }
        } else { w.orderOut(nil) }
        return false
    }
    func windowWillClose(_ n: Notification) {
        pages.forEach { $0.close() }
        pages = []; current = nil
        Shell.all.removeAll { $0 === self }
    }
}

extension Page {
    func applySymbol(_ s: String) {
        web.callAsyncJavaScript("window.__tvw && __tvw.setSymbol(s)", arguments: ["s": s], in: nil, in: .page, completionHandler: nil)
    }
}
