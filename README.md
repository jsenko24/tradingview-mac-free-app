# TradingView Mac Free App (unofficial)

A small open source macOS app that shows tradingview.com in its own window: tabs with live prices, dark look, system notifications for alerts. Written in Swift, no dependencies. The interface is in Polish.

**[Download the installer (.dmg)](https://github.com/jsenko24/tradingview-mac-free-app/raw/main/download/TradingView-Mac-Free-App.dmg)** for Apple silicon and Intel, macOS 14 or later. The app is not notarized by Apple, so on first launch macOS blocks it. If you trust it, allow it in System Settings > Privacy & Security > Open Anyway.

> **Unofficial project.** Not affiliated with, endorsed by or sponsored by TradingView, Inc. "TradingView" is a trademark of its owner. The app only displays the public website, and you sign in with your own account. TradingView's own free app is at [tradingview.com/desktop](https://www.tradingview.com/desktop/).

## Po polsku

Nieoficjalna aplikacja na Maca, która pokazuje stronę TradingView we własnym oknie.

- **Start:** ekran logowania, potem płynne przejście do wykresu.
- **Karty:** logo, symbol, cena i zmiana na żywo. Można je przesuwać, przenosić do nowego okna i łączyć kolorem, żeby zmieniały symbol razem.
- **Powiadomienia:** alerty z TradingView jako powiadomienia macOS, także przy zamkniętym oknie. Aplikacja musi być uruchomiona, a Mac nie może spać.
- **Prywatność:** aplikacja nie ma własnego serwera ani statystyk. Logowanie odbywa się na stronie TradingView.

### Instalacja

1. [Pobierz instalator (.dmg)](https://github.com/jsenko24/tradingview-mac-free-app/raw/main/download/TradingView-Mac-Free-App.dmg). Jeden plik działa na Macach z procesorem Apple i Intel. Potrzebny jest macOS 14 lub nowszy.
2. Otwórz go i przeciągnij aplikację do folderu Applications (Programy).
3. Uruchom aplikację. macOS ją zablokuje, bo nie jest podpisana płatnym certyfikatem Apple.
4. Jeśli ufasz temu kodowi, otwórz Ustawienia systemowe > Prywatność i ochrona, przewiń w dół i kliknij „Otwórz mimo to”. Robi się to raz.

Zezwól na powiadomienia, a potem sprawdź je: „…” > „Wyślij testowe powiadomienie”.

### Budowanie ze źródeł

Potrzebujesz narzędzi Apple (`xcode-select --install`).

```sh
git clone https://github.com/jsenko24/tradingview-mac-free-app.git
cd tradingview-mac-free-app
./build.sh
cp -R "build/TradingView Mac Free App.app" /Applications/
```

Instalator DMG na oba procesory: `./package.sh 1.0.0` (pobiera narzędzie `dmgbuild`, potrzebny Python 3).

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
- Wersję Intel sprawdzono na Macu z procesorem Apple przez Rosettę, nie na prawdziwym Macu z Intelem.

## Pliki

| Plik | Rola |
|---|---|
| `src/main.swift` | start i menu |
| `src/Shell.swift` | okno, karty, logowanie |
| `src/Page.swift` | strona, okienka, pobieranie |
| `src/Notifier.swift` | powiadomienia |
| `src/bridge.js` | łączy stronę z aplikacją |
| `src/SelfTest.swift` | testy |
| `package.sh`, `installer/` | tworzenie instalatora DMG |
| `download/` | gotowy instalator i jego suma kontrolna |

## License

[MIT](LICENSE). The license covers this code only, not TradingView's name, logo, website or data.
