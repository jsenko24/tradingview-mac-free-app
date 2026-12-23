# TradingView Mac Free App (unofficial)

A small open source macOS app that shows tradingview.com in its own window: tabs with live prices, dark look, system notifications for alerts. Written in Swift, no dependencies. The interface is in Polish.

> **Unofficial project.** Not affiliated with, endorsed by or sponsored by TradingView, Inc. "TradingView" is a trademark of its owner. The app only displays the public website, and you sign in with your own account. TradingView's own free app is at [tradingview.com/desktop](https://www.tradingview.com/desktop/).

## Po polsku

Nieoficjalna aplikacja na Maca, która pokazuje stronę TradingView we własnym oknie.

- **Start:** ekran logowania, potem płynne przejście do wykresu.
- **Karty:** logo, symbol, cena i zmiana na żywo. Można je przesuwać, przenosić do nowego okna i łączyć kolorem, żeby zmieniały symbol razem.
- **Powiadomienia:** alerty z TradingView jako powiadomienia macOS, także przy zamkniętym oknie. Aplikacja musi być uruchomiona, a Mac nie może spać.
- **Prywatność:** aplikacja nie ma własnego serwera ani statystyk. Logowanie odbywa się na stronie TradingView.

### Instalacja

Potrzebujesz macOS 14 lub nowszego i narzędzi Apple (`xcode-select --install`).

```sh
git clone https://github.com/jsenko24/tradingview-mac-free-app.git
cd tradingview-mac-free-app
./build.sh
cp -R "build/TradingView Mac Free App.app" /Applications/
```

Przy pierwszym uruchomieniu zezwól na powiadomienia. Potem sprawdź je: „…” > „Wyślij testowe powiadomienie”.

### Własne ustawienia

Utwórz plik `local/config.sh` (folder `local/` nie trafia do repozytorium):

```sh
NAME="Moje wykresy"
HOME_URL="https://pl.tradingview.com/chart/TWOJ_UKLAD/"
```

Własny znak: biały PNG z przezroczystym tłem jako `local/logo.png`.

### Testy

```sh
./build.sh test
./test.sh login full
```

Test `long` trwa ponad 5 minut i sprawdza odświeżanie cen przy zamkniętym oknie: `MAX=400 ./test.sh long`.

### Ograniczenia

- Alerty sprawdzono na symulowanych wiadomościach, nie na prawdziwym alercie z zalogowanego konta.
- Aplikacja korzysta z wewnętrznych elementów strony, więc zmiana po stronie TradingView może coś zepsuć.
- Przetestowano na Macu z procesorem Apple. Na Macu z procesorem Intel nie sprawdzano.

## Pliki

| Plik | Rola |
|---|---|
| `src/main.swift` | start i menu |
| `src/Shell.swift` | okno, karty, logowanie |
| `src/Page.swift` | strona, okienka, pobieranie |
| `src/Notifier.swift` | powiadomienia |
| `src/bridge.js` | łączy stronę z aplikacją |
| `src/SelfTest.swift` | testy |

## License

[MIT](LICENSE). The license covers this code only, not TradingView's name, logo, website or data.
