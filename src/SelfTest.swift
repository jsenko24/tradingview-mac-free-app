#if SELFTEST
import AppKit
import WebKit

/// Tylko w wersji testowej. TVW_MODE: login | full | long | hold. Wynik i zrzuty trafiają do TVW_OUT.
enum SelfTest {
    static func run(_ s: Shell, cookies: [HTTPCookie]) {
        let env = ProcessInfo.processInfo.environment, mode = env["TVW_MODE"] ?? "full"
        let out = URL(fileURLWithPath: env["TVW_OUT"] ?? "/tmp")
        ["tabs", "tabIndex"].forEach { defaults.removeObject(forKey: $0) }
        let anon = URL(string: "https://pl.tradingview.com/chart/?symbol=" + (mode == "long" ? "BINANCE%3ABTCUSDT" : "TVC%3AGOLD"))!
        Task { @MainActor in
            var r: [String: Any] = ["signedInCookie": Shell.hasSession(cookies), "cookieNames": Set(cookies.map(\.name)).sorted()]
            func js(_ c: String, _ p: Page? = nil) async -> Any? { guard let w = (p ?? s.current)?.web else { return nil }; return try? await w.callAsyncJavaScript(c, contentWorld: .page) }
            func sleep(_ t: Double) async { try? await Task.sleep(nanoseconds: UInt64(t * 1e9)) }
            func until(_ t: Double, _ f: () async -> Bool) async -> Bool { let e = Date(timeIntervalSinceNow: t); while Date() < e { if await f() { return true }; await sleep(0.25) }; return false }
            @MainActor func shot(_ n: String) async {
                guard let i = try? await s.current?.web.takeSnapshot(configuration: nil), let root = s.window?.contentView else { return }
                // Zrzut całego okna: strona + pasek (razem z przyciskami okna) narysowane osobno.
                let frame = root.superview!, img = NSImage(size: frame.bounds.size)
                let rep = frame.bitmapImageRepForCachingDisplay(in: frame.bounds)!
                frame.cacheDisplay(in: frame.bounds, to: rep)
                img.lockFocus()
                rep.draw(in: frame.bounds)
                i.draw(in: s.current!.web.convert(s.current!.web.bounds, to: frame))
                img.unlockFocus()
                try? NSBitmapImageRep(data: img.tiffRepresentation!)?.representation(using: .png, properties: [:])?.write(to: out.appendingPathComponent(n))
            }
            s.start(signedIn: false)
            // Zasłonięte okno nie rysuje wykresu, więc testowe jest na wierzchu, ale przezroczyste i nieklikalne.
            s.window?.level = .floating; s.window?.alphaValue = 0.02; s.window?.ignoresMouseEvents = true
            s.window?.orderFrontRegardless()
            r["login.isLogin"] = s.isLogin
            #if arch(x86_64)
            r["arch"] = "x86_64"
            #else
            r["arch"] = "arm64"
            #endif
            r["name"] = appName; r["home"] = homeURL.absoluteString; r["loginURL"] = loginURL.absoluteString
            r["login.splashGone"] = await until(20) { s.splash == nil }
            r["login.url"] = s.current?.web.url?.absoluteString
            r["login.fields"] = await js("return [...document.querySelectorAll('button')].map(b=>b.innerText.trim()).filter(Boolean).slice(0,8)")
            if mode == "login" {
                await sleep(2); await shot("logowanie.png")
                r["google"] = await js("return [...document.querySelectorAll('iframe')].map(i=>[i.src.slice(0,160),getComputedStyle(i).colorScheme])")
                try? "ok".write(to: out.appendingPathComponent("gotowe"), atomically: true, encoding: .utf8); await sleep(Double(env["TVW_HOLD"] ?? "0")!)
            } else {
                // Strona sama przechodzi do /chart/ po zalogowaniu. Tu udaję to jako gość.
                Shell.guest = true
                _ = await js("setTimeout(()=>location.href='\(anon.absoluteString)',50);return 1")
                r["go.leftLogin"] = await until(15) { !s.isLogin }
                r["go.splashShown"] = s.splash != nil
                r["go.splashGone"] = await until(20) { s.splash == nil }
                r["go.canvas"] = await js("return document.querySelectorAll('canvas').length")
                _ = await until(10) { s.current?.logo != nil }
                r["tab.logo"] = s.current?.logo != nil
                r["tab.title"] = s.current?.title
                r["api.symbol"] = await js("return window.__tvw.symbol()")
            }
            let first = s.current!
            func tree(_ v: NSView, _ d: Int = 0) -> String {
                String(repeating: " ", count: d) + "\(type(of: v)) \(v.frame) hidden=\(v.isHidden) alpha=\(v.alphaValue)\n" + (d < 3 ? v.subviews.map { tree($0, d + 1) }.joined() : "")
            }
            r["tree"] = tree(s.window!.contentView!.superview!).components(separatedBy: "\n")
            r["layoutRect"] = "\(s.window!.contentLayoutRect) \(s.window!.frame)"
            r["css"] = await js("const h=document.documentElement;const q=x=>{const e=document.querySelector(x);return e?getComputedStyle(e).backgroundColor+' '+e.getBoundingClientRect().height:null};return {cls:h.className,dpr:devicePixelRatio,w:innerWidth,h:innerHeight,touch:navigator.maxTouchPoints,coarse:matchMedia('(pointer:coarse)').matches,hover:matchMedia('(hover:hover)').matches,top:q('.layout__area--top'),tb:q('#header-toolbar-symbol-search'),body:getComputedStyle(document.body).backgroundColor,left:q('.layout__area--left')}")
            let probe = "return await new Promise(ok=>{let n=0;const f=()=>{n++;requestAnimationFrame(f)};requestAnimationFrame(f);setTimeout(()=>ok({raf:n,vis:document.visibilityState,focus:document.hasFocus(),legend:document.querySelector('[data-name=legend-source-item]')?.innerText,imgs:[...document.images].map(i=>i.src).slice(0,12),svg:[...document.querySelectorAll('[class*=logo]')].slice(0,6).map(e=>e.outerHTML.slice(0,250))}),1500)})"
            r["probe1"] = await js(probe)
            r["occluded1"] = !s.window!.occlusionState.contains(.visible)
            await shot("wykres.png")
            if mode == "debug" {
                await sleep(4)
                r["probe2"] = await js(probe); r["occluded2"] = !s.window!.occlusionState.contains(.visible)
                await shot("wykres2.png")
            }
            if mode == "debug" { try? JSONSerialization.data(withJSONObject: r, options: [.prettyPrinted, .sortedKeys]).write(to: out.appendingPathComponent("wynik.json")); await sleep(25); NSApp.terminate(nil); return }
            if mode == "shots" {      // zdjęcia do README, bez konta
                for (q, l) in [("BINANCE%3ABTCUSDT", 1), ("BINANCE%3ABTCUSDT&interval=60", 1), ("NASDAQ%3AAAPL", 0), ("FX%3AEURUSD", 0)] {
                    s.newTab(); let p = s.current!; p.link = l
                    p.open(URL(string: "https://pl.tradingview.com/chart/?symbol=" + q)!)
                    _ = await until(12) { p.ready && p.logo != nil }
                }
                for p in s.pages {     // baner cookies zasłania wykres: w profilu testowym klikamy odmowę
                    _ = await js("[...document.querySelectorAll('button')].find(b=>/^(Nie zezwalaj|Don.t allow)$/.test(b.innerText.trim()))?.click();return 1", p)
                }
                s.strip.tabs.forEach { $0.update() }
                for i in [0, 2, 3] { s.select(s.pages[i]); await sleep(5); await shot("zdjecie\(i).png") }
            }
            if mode == "hold" {
                s.newTab(); await sleep(12); s.pages.first!.link = 1; s.pages.last!.link = 1; s.strip.tabs.forEach { $0.update() }; s.select(first); await sleep(1); await shot("karty.png")
                try? "ok".write(to: out.appendingPathComponent("gotowe"), atomically: true, encoding: .utf8)
                await sleep(Double(env["TVW_HOLD"] ?? "120")!)
            }
            if mode == "long" {
                _ = await js("window.__rx=0;const s=WebSocket.prototype;return 1")
                s.window?.performClose(nil)
                r["long.visible"] = s.window?.isVisible
                var changes = 0, perMinute: [Int] = [], last = first.title
                for _ in 0..<5 {
                    changes = 0
                    for _ in 0..<240 { await sleep(0.25); if first.title != last { last = first.title; changes += 1 } }
                    perMinute.append(changes)
                }
                r["long.priceUpdatesPerMinuteWindowClosed"] = perMinute
                r["long.state"] = await js("return document.visibilityState")
            }
            if mode == "full" {
                s.newTab()
                let second = s.current!
                r["tabs.two"] = s.pages.count == 2 && second !== first
                _ = await until(20) { await js("return window.__tvw?.symbol()", second) as? String != nil }
                await sleep(1.5)
                first.link = 2; second.link = 2
                _ = await js("window.TradingViewApi.activeChart().setSymbol('NASDAQ:AAPL');return 1", second)
                r["link.synced"] = await until(12) { (await js("return window.__tvw.symbol()", first) as? String ?? "").contains("AAPL") }
                r["saved.tabs"] = (defaults.array(forKey: "tabs") ?? []).count
                s.closeTab(second)
                r["tabs.afterClose"] = s.pages.count
                s.closeTab(first)
                r["close.lastHides"] = s.window?.isVisible == false && s.pages.count == 1
                r["inject"] = await js("""
                const ws=new WebSocket('wss://pushstream.tradingview.com/message-pipe-ws/public');
                const send=(p)=>ws.dispatchEvent(new MessageEvent('message',{data:JSON.stringify({id:1,channel:'x',text:{channel:'pricealerts',content:{m:'alert_fired',p}}})}));
                const a={fire_id:101,alert_id:5,symbol:'={"symbol":"TVC:GOLD","session":"regular"}',name:'Złoto przebiło 4000 i idzie dalej w górę',message:'Sprawdź wykres',popup:true,sound_file:null};
                send(a);send(a);send({...a,fire_id:102,mute_reason:'x'});send({...a,fire_id:103,popup:false});
                send({fire_id:104,symbol:'BINANCE:BTCUSDT',description:'BTCUSDT Crossing 100000',popup:true,sound_file:'alert/fired'});
                new Notification('Alert na GOLD',{body:'Złoto przebiło 4000 i idzie da...'});
                const n=new Notification('Nowa wiadomość',{body:'Ktoś odpisał'});n.onclick=()=>window.__clicked=1;ws.close();return true
                """)
                await sleep(1)
                r["notify.titles"] = Notifier.shared.log.map { $0["title"]! }
                (NSApp.delegate as? AppDelegate)?.notificationClicked(pageID: "n2", page: first.id)
                r["notify.click"] = await until(3) { await js("return window.__clicked||0") as? Int == 1 }
                r["notify.windowBack"] = s.window?.isVisible
                _ = await js("window.__p=window.open('about:blank','login','width=500,height=600');return 1")
                await sleep(1)
                r["popup.open"] = Page.all.filter(\.popup).count
                r["popup.opener"] = await js("return !!(window.__p&&window.__p.opener===window)")
                _ = await js("window.__p.close();return 1"); await sleep(1)
                r["popup.closed"] = Page.all.filter(\.popup).isEmpty
                _ = await js("window.open('https://pl.tradingview.com/symbols/TVC-GOLD/');return 1"); await sleep(1)
                r["link.newTab"] = s.pages.count == 2
                s.detach(s.current!)
                r["detach"] = Shell.all.count == 2 && s.pages.count == 1
                Shell.all.last?.window?.close(); await sleep(0.3)
                r["detach.closed"] = Shell.all.count == 1
                _ = await js("const a=document.createElement('a');a.href=URL.createObjectURL(new Blob(['a,b'],{type:'text/csv'}));a.download='tvw-selftest.csv';document.body.append(a);a.click();return 1")
                let f = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0].appendingPathComponent("tvw-selftest.csv")
                r["download"] = await until(5) { (try? String(contentsOf: f, encoding: .utf8)) == "a,b" }
                try? FileManager.default.removeItem(at: f)
                // Sesja wygasła: strona zgłasza „niezalogowany”, ma wrócić logowanie
                Shell.guest = false
                s.authReported(false, by: first)
                r["logout.backToLogin"] = s.isLogin && s.pages.count == 1
                s.authReported(true, by: s.current!)
                r["login.byAuth"] = !s.isLogin
            }
            let d = try! JSONSerialization.data(withJSONObject: r, options: [.prettyPrinted, .sortedKeys])
            try? d.write(to: out.appendingPathComponent("wynik.json"))
            NSApp.terminate(nil)
        }
    }
}
#endif
