#!/bin/bash
# ./test.sh login full hold debug long   (najpierw ./build.sh test)
# ARCH=x86_64 ./test.sh ...  sprawdza wersję Intel (na Macu z Apple przez Rosettę)
# Uruchamia testy równolegle w osobnych kopiach aplikacji i czeka na wyniki
cd "$(dirname "$0")"; T=${TVW_TMP:-/tmp/tvwtest}; mkdir -p "$T"
for m in "$@"; do rm -rf "$T/$m"; mkdir -p "$T/$m"; A="$T/TVTest-$m.app"; rm -rf "$A"; cp -R "$(ls -d build/*Test.app | head -1)" "$A"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.tvselftest.$m" "$A/Contents/Info.plist"; codesign --force --deep -s - "$A" 2>/dev/null
open -n -g ${ARCH:+--arch $ARCH} "$A" --stderr "$T/$m/err.txt" --env TVW_MODE=$m --env TVW_OUT="$T/$m" --env TVW_HOLD=${HOLD:-60}; done
for i in $(seq 1 ${MAX:-80}); do d=1; for m in "$@"; do [ -f "$T/$m/wynik.json" ] || [ -f "$T/$m/gotowe" ] || grep -q Fatal "$T/$m/err.txt" || d=0; done; [ $d = 1 ] && break; sleep 1; done
echo "po ${i}s"; for m in "$@"; do echo "$T/$m"; grep Fatal "$T/$m/err.txt"; done; true
