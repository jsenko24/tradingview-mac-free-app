import AppKit

let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "TradingView Mac Free App"
let defaults = UserDefaults.standard
/// Wykres startowy. Własny adres ustawia się w local/config.sh.
let homeURL = (Bundle.main.object(forInfoDictionaryKey: "TVHomeURL") as? String).flatMap(URL.init(string:)) ?? newTabURL
let newTabURL = URL(string: "https://pl.tradingview.com/chart/")!
let loginURL: URL = {
    var c = URLComponents(string: "https://pl.tradingview.com/accounts/signin/")!
    let next = homeURL.path + (homeURL.path.hasSuffix("/") ? "" : "/") + (homeURL.query(percentEncoded: true).map { "?" + $0 } ?? "")
    c.percentEncodedQuery = "next=" + next.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
    return c.url!
}()

func rgb(_ h: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
}

func isTradingView(_ host: String?) -> Bool {
    guard let h = host?.lowercased() else { return false }
    return h == "tradingview.com" || h.hasSuffix(".tradingview.com")
}

/// Strony logowania, które muszą zostać w aplikacji, żeby logowanie wróciło do TradingView.
func isSignIn(_ url: URL) -> Bool {
    guard let h = url.host?.lowercased() else { return false }
    let p = url.path.lowercased()
    switch h {
    case "accounts.google.com", "appleid.apple.com", "login.yahoo.com", "api.login.yahoo.com": return true
    case "www.facebook.com", "facebook.com", "m.facebook.com": return p.contains("/dialog/oauth") || p.contains("/login")
    case "x.com", "twitter.com", "api.twitter.com", "api.x.com": return p.contains("/oauth")
    case "www.linkedin.com", "linkedin.com": return p.contains("/oauth")
    default: return false
    }
}


/// Adres wykresu. URL.path gubi końcowy ukośnik, więc „/chart/” to tu „/chart”.
func isChart(_ u: URL?) -> Bool {
    guard let u, isTradingView(u.host) else { return false }
    return u.path == "/chart" || u.path.hasPrefix("/chart/")
}
