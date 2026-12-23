<p align="center">
  <img src="docs/banner.webp" width="100%" alt="TradingView Mac Free App: a chart with tabs in its own dark Mac window">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-2563EB?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Apple%20%2B%20Intel-universal-7C3AED?style=for-the-badge" alt="Universal: Apple silicon and Intel">
  <img src="https://img.shields.io/badge/Swift-no%20dependencies-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift, no dependencies">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-16A34A?style=for-the-badge" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/jsenko24/tradingview-mac-free-app/raw/main/download/TradingView-Mac-Free-App.dmg"><img src="https://img.shields.io/badge/%E2%AC%87%20%20Download%20for%20Mac-.dmg-06B6D4?style=for-the-badge&labelColor=0E7490" height="44" alt="Download for Mac (.dmg)"></a>
</p>

<p align="center">
  <b><a href="#english">🇬🇧 English</a></b> &nbsp;·&nbsp; <b><a href="#polski">🇵🇱 Polski</a></b>
</p>

> [!IMPORTANT]
> **Unofficial project.** Not affiliated with, endorsed by or sponsored by TradingView, Inc. "TradingView" is a trademark of its owner. The app only displays the public website, and you sign in with your own account. TradingView's own free app is at [tradingview.com/desktop](https://www.tradingview.com/desktop/).

<h2 id="english">🇬🇧 English</h2>

A small open source Mac app that gives tradingview.com its own window, with tabs, live prices and system notifications. The app is in Polish and opens the Polish version of the website.

<p align="center">
  <img src="docs/hero.webp" width="100%" alt="Gold chart with five tabs and a watchlist">
</p>

### ✨ Features

<table>
  <tr>
    <td width="50%"><img src="docs/tabs.webp" alt="Tabs with logo, symbol and live price. Two tabs are linked with a blue line"></td>
    <td width="50%"><img src="docs/alerts.webp" alt="Illustration of alert notifications"></td>
  </tr>
  <tr>
    <td valign="top"><b>📊 Live tabs</b><br>Logo, symbol, price and change in every tab. Drag to reorder, or move a tab to a new window.</td>
    <td valign="top"><b>🔔 Alerts</b><br>TradingView alerts as macOS notifications, even with the window closed. The app must be running and the Mac awake.</td>
  </tr>
  <tr>
    <td valign="top"><b>🔗 Linked charts</b><br>Give tabs the same colour and they change symbol together.</td>
    <td valign="top"><b>🔒 Private</b><br>No server of its own and no analytics. You sign in on TradingView's page.</td>
  </tr>
</table>

### 📦 Install

<p align="center">
  <img src="docs/installer.webp" width="75%" alt="Installer window: drag the app into Applications">
</p>

1. **[Download the installer](https://github.com/jsenko24/tradingview-mac-free-app/raw/main/download/TradingView-Mac-Free-App.dmg)**. One file works on Apple silicon and Intel, macOS 14 or later.
2. Open it and drag the app into **Applications**.
3. Start the app. macOS blocks it, because it is not notarized by Apple.
4. If you trust this code, go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You do this once.

Allow notifications, then test them: **…** > **Wyślij testowe powiadomienie** (Send a test notification).

### ⌨️ Shortcuts

| Keys | Action |
|---|---|
| <kbd>⌘</kbd> <kbd>T</kbd> | New tab |
| <kbd>⌘</kbd> <kbd>N</kbd> | New window |
| <kbd>⌘</kbd> <kbd>W</kbd> | Close tab |
| <kbd>⌘</kbd> <kbd>1</kbd> to <kbd>8</kbd> | Go to a tab, <kbd>9</kbd> is the last one |
| <kbd>⌃</kbd> <kbd>Tab</kbd> | Next tab |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>H</kbd> | Your main chart |

<details>
<summary><b>🛠️ Build from source</b></summary>

You need Apple's command line tools (`xcode-select --install`).

```sh
git clone https://github.com/jsenko24/tradingview-mac-free-app.git
cd tradingview-mac-free-app
./build.sh
cp -R "build/TradingView Mac Free App.app" /Applications/
```

Universal DMG installer: `./package.sh 1.0.0` (downloads `dmgbuild`, needs Python 3).

**Your own settings.** Create `local/config.sh`. The `local/` folder stays out of the repository.

```sh
NAME="My charts"
HOME_URL="https://pl.tradingview.com/chart/YOUR_LAYOUT/"
```

For your own icon, add a white PNG with a transparent background as `local/logo.png`.

**Tests**

```sh
./build.sh test
./test.sh login full
```

The `long` test takes over 5 minutes and checks that prices keep updating with the window closed: `MAX=400 ./test.sh long`.

</details>

<details>
<summary><b>⚠️ Known limits</b></summary>

- Alerts were tested with simulated messages, not with a real alert from a signed-in account.
- The app relies on internal parts of the website, so a change on TradingView's side can break something.
- The Intel version was tested on an Apple silicon Mac through Rosetta, not on a real Intel Mac.

</details>

<p align="right"><a href="#polski">🇵🇱 Polski ↓</a></p>

---

<h2 id="polski">🇵🇱 Polski</h2>

Mała, otwarta aplikacja na Maca, która daje stronie tradingview.com własne okno z kartami, cenami na żywo i powiadomieniami systemowymi. Projekt nieoficjalny, niezwiązany z TradingView, Inc.

<p align="center">
  <img src="docs/stock.webp" width="100%" alt="Wykres Apple z pięcioma kartami i listą obserwowanych">
</p>

### ✨ Funkcje

| | |
|---|---|
| 📊 **Karty na żywo** | Logo, symbol, cena i zmiana w każdej karcie. Możesz je przesuwać i przenosić do nowego okna. |
| 🔗 **Połączone wykresy** | Karty w tym samym kolorze zmieniają symbol razem. |
| 🔔 **Powiadomienia** | Alerty z TradingView jako powiadomienia macOS, także przy zamkniętym oknie. Aplikacja musi być uruchomiona, a Mac nie może spać. |
| 🔒 **Prywatność** | Bez własnego serwera i bez statystyk. Logujesz się na stronie TradingView. |

### 📦 Instalacja

1. **[Pobierz instalator](https://github.com/jsenko24/tradingview-mac-free-app/raw/main/download/TradingView-Mac-Free-App.dmg)**. Jeden plik działa na Macach z procesorem Apple i Intel, od macOS 14.
2. Otwórz go i przeciągnij aplikację do folderu **Applications** (Programy).
3. Uruchom aplikację. macOS ją zablokuje, bo nie jest poświadczona przez Apple.
4. Jeśli ufasz temu kodowi, otwórz **Ustawienia systemowe > Prywatność i ochrona**, przewiń w dół i kliknij **Otwórz mimo to**. Robi się to raz.

Zezwól na powiadomienia, a potem sprawdź je: **…** > **Wyślij testowe powiadomienie**.

### ⌨️ Skróty

| Klawisze | Działanie |
|---|---|
| <kbd>⌘</kbd> <kbd>T</kbd> | Nowa karta |
| <kbd>⌘</kbd> <kbd>N</kbd> | Nowe okno |
| <kbd>⌘</kbd> <kbd>W</kbd> | Zamknij kartę |
| <kbd>⌘</kbd> <kbd>1</kbd> do <kbd>8</kbd> | Przejdź do karty, <kbd>9</kbd> to ostatnia |
| <kbd>⌃</kbd> <kbd>Tab</kbd> | Następna karta |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>H</kbd> | Twój główny wykres |

<details>
<summary><b>🛠️ Budowanie ze źródeł</b></summary>

Potrzebujesz narzędzi Apple (`xcode-select --install`).

```sh
git clone https://github.com/jsenko24/tradingview-mac-free-app.git
cd tradingview-mac-free-app
./build.sh
cp -R "build/TradingView Mac Free App.app" /Applications/
```

Instalator DMG na oba procesory: `./package.sh 1.0.0` (pobiera `dmgbuild`, potrzebny Python 3).

**Własne ustawienia.** Utwórz plik `local/config.sh`. Folder `local/` nie trafia do repozytorium.

```sh
NAME="Moje wykresy"
HOME_URL="https://pl.tradingview.com/chart/TWOJ_UKLAD/"
```

Własny znak: biały PNG z przezroczystym tłem jako `local/logo.png`.

**Testy**

```sh
./build.sh test
./test.sh login full
```

Test `long` trwa ponad 5 minut i sprawdza odświeżanie cen przy zamkniętym oknie: `MAX=400 ./test.sh long`.

</details>

<details>
<summary><b>⚠️ Ograniczenia</b></summary>

- Alerty sprawdzono na symulowanych wiadomościach, nie na prawdziwym alercie z zalogowanego konta.
- Aplikacja korzysta z wewnętrznych elementów strony, więc zmiana po stronie TradingView może coś zepsuć.
- Wersję Intel sprawdzono na Macu z procesorem Apple przez Rosettę, nie na prawdziwym Macu z Intelem.

</details>

---

<p align="center">
  <a href="LICENSE">MIT License</a>. It covers this code only, not TradingView's name, logo, website or data.
</p>
