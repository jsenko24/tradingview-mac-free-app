#!/bin/zsh
# ./build.sh          buduje aplikację do folderu build/
# ./build.sh test     buduje wersję testową (osobne dane, bez powiadomień systemowych)
# Własne ustawienia (nazwa, wykres startowy, logo): patrz README, folder local/ nie trafia do repozytorium.
set -euo pipefail
cd "${0:A:h}"; mkdir -p build
NAME="TradingView Mac Free App"; ID=io.github.jsenko24.tradingview-mac-free-app; HOME_URL="https://pl.tradingview.com/chart/"
[[ -z "${PUBLIC:-}" && -f local/config.sh ]] && source local/config.sh
LOGO=src/logo.png; [[ -z "${PUBLIC:-}" && -f local/logo.png ]] && LOGO=local/logo.png
FLAGS=(-O); if [[ "${1:-}" == test ]]; then NAME="$NAME Test"; ID="$ID.test"; FLAGS=(-O -D SELFTEST); fi
APP="build/$NAME.app"; rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [[ ! -f build/AppIcon.icns || src/icon.swift -nt build/AppIcon.icns || "$(cat build/logo.txt 2>/dev/null)" != "$(shasum "$LOGO")" ]]; then
  mkdir -p build/AppIcon.iconset; swiftc src/icon.swift -o build/icon-tool; build/icon-tool build/AppIcon.iconset "$LOGO"
  iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns; shasum "$LOGO" > build/logo.txt
fi
# ARCHS="arm64 x86_64" daje jedną aplikację na procesory Apple i Intel
PARTS=()
for A in ${=ARCHS:-$(uname -m)}; do
  swiftc -swift-version 5 -target "$A-apple-macos14.0" "${FLAGS[@]}" src/main.swift src/Common.swift src/Notifier.swift src/Page.swift src/Shell.swift src/SelfTest.swift -o "build/TradingView-$A"
  PARTS+=("build/TradingView-$A")
done
lipo -create "${PARTS[@]}" -output "$APP/Contents/MacOS/TradingView"; rm -f "${PARTS[@]}"
cp src/bridge.js "$LOGO" build/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$NAME</string><key>CFBundleDisplayName</key><string>$NAME</string>
<key>CFBundleIdentifier</key><string>$ID</string><key>CFBundleExecutable</key><string>TradingView</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>${VERSION:-1.0}</string><key>CFBundleVersion</key><string>1</string>
<key>TVHomeURL</key><string>${HOME_URL//&/&amp;}</string>
<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundleDevelopmentRegion</key><string>pl</string>
<key>CFBundleLocalizations</key><array><string>pl</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string><key>LSApplicationCategoryType</key><string>public.app-category.finance</string>
<key>NSHighResolutionCapable</key><true/><key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSDownloadsFolderUsageDescription</key><string>Tu zapisują się pliki i zrzuty wykresów pobrane z TradingView.</string>
<key>NSCameraUsageDescription</key><string>Potrzebne tylko do transmisji na TradingView.</string>
<key>NSMicrophoneUsageDescription</key><string>Potrzebne tylko do transmisji na TradingView.</string>
</dict></plist>
P
plutil -lint -s "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"; codesign --verify --strict "$APP"
echo "OK $APP"
