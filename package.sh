#!/bin/zsh
# ./package.sh 1.0.0   buduje instalator DMG (procesory Apple i Intel) do folderu build/
set -euo pipefail
cd "${0:A:h}"; export VERSION="${1:-1.0.0}" PUBLIC=1 ARCHS="arm64 x86_64"
NAME="TradingView Mac Free App"; DMG="build/TradingView-Mac-Free-App-$VERSION.dmg"
./build.sh
[[ -x build/venv/bin/dmgbuild ]] || { python3 -m venv build/venv; build/venv/bin/pip -q install --disable-pip-version-check dmgbuild==1.6.5; }
swiftc installer/background.swift -o build/bg-tool; build/bg-tool build/bg.png 1; build/bg-tool build/bg@2x.png 2
tiffutil -cathidpicheck build/bg.png build/bg@2x.png -out build/bg.tiff 2>/dev/null
rm -f "$DMG"; build/venv/bin/dmgbuild -s installer/settings.py "$NAME" "$DMG" >/dev/null
hdiutil verify -quiet "$DMG"; (cd build; shasum -a 256 "${DMG:t}")
