#!/bin/bash
# Voxly — native macOS ilovasini yigʻadi → ~/Applications/Voxly.app
#
# Nutq dvigateli — tinyasr (Rust, statik): manbasi va modellarini shu skript
# pinlangan commit'dan oʻzi oladi (scripts/bogliqliklar.env). Kerak: Xcode CLT, Rust.
#   Apple Silicon: arm64; `rustup target add x86_64-apple-darwin` boʻlsa — universal.
#   Intel:         x86_64; tarqatish uchun `UNIVERSAL=1` — ikkalasi.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SRC/.." && pwd)"
# Versiya — `VERSION` faylidan (yagona manba), Info.plist ga quyida yoziladi.
# shellcheck source=../scripts/versiya.sh
source "$ROOT/scripts/versiya.sh"
# shellcheck source=../scripts/bogliqliklar.sh
source "$ROOT/scripts/bogliqliklar.sh"

NOM="Voxly"
BUNDLE_ID="app.voxly.mac"
TA="$ROOT/tinyasr"
MODELLAR="$ROOT/tinyasr-modellar"
tinyasr_tayyorla "$TA"
tinyasr_modellari "$MODELLAR"
APP="${APP_OUT:-$HOME/Applications/$NOM.app}"

# Qaysi arxitekturalar: Intel mashinada — x86_64 (UNIVERSAL=1 — arm64 ham, u
# `rustup target add aarch64-apple-darwin` talab qiladi); Apple Silicon'da —
# arm64, Rust'ning x86_64 kutubxonasi oʻrnatilgan boʻlsa universal.
if [ "$(uname -m)" = "x86_64" ]; then
    ARCHS=("x86_64")
    if [ "${UNIVERSAL:-0}" = 1 ]; then ARCHS+=("arm64"); fi
else
    ARCHS=("arm64")
    if [ -d "$(PATH="$HOME/.cargo/bin:$PATH" rustc --print sysroot)/lib/rustlib/x86_64-apple-darwin" ]; then
        ARCHS+=("x86_64")
    else
        echo "⚠ Faqat arm64 — Intel Mac'larda ishga tushmaydi (rustup target add x86_64-apple-darwin)." >&2
    fi
fi

SWIFT_SRCS=("$SRC"/*.swift)

COMMON_FW="-framework Foundation -framework AVFoundation \
    -framework AppKit -framework QuartzCore -framework CoreGraphics \
    -framework Carbon -framework ApplicationServices -framework ServiceManagement"

echo "[1/3] Kompilyatsiya + linking (${ARCHS[*]})..."
EXES=()
for ARCH in "${ARCHS[@]}"; do
    TRIPLE="$ARCH-apple-macos13.0"
    echo "  -> $ARCH"
    LIB="$(tinyasr_yig "$TA" "${ARCH/arm64/aarch64}-apple-darwin")"
    OBJ=()
    for c in nutq_bridge nutq_matn; do
        clang -c "$SRC/$c.c" -arch "$ARCH" -O2 -Wall -Wextra -Werror -mmacosx-version-min=13.0 \
            -I"$TA/include" -o "$SRC/$c.$ARCH.o"
        OBJ+=("$SRC/$c.$ARCH.o")
    done
    # shellcheck disable=SC2086  # $COMMON_FW — bayroqlar roʻyxati, ataylab boʻlinadi
    swiftc -O -target "$TRIPLE" "${SWIFT_SRCS[@]}" "${OBJ[@]}" \
        -import-objc-header "$SRC/Bridging.h" \
        "$LIB" $COMMON_FW \
        -o "$SRC/$NOM.$ARCH"
    EXES+=("$SRC/$NOM.$ARCH")
done

if [ ${#EXES[@]} -gt 1 ]; then
    lipo -create "${EXES[@]}" -output "$SRC/$NOM"
else
    cp "${EXES[0]}" "$SRC/$NOM"
fi
rm -f "$SRC"/nutq_bridge.*.o "$SRC"/nutq_matn.*.o "$SRC/$NOM".arm64 "$SRC/$NOM".x86_64

echo "[2/3] .app bundle..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
mv "$SRC/$NOM" "$APP/Contents/MacOS/$NOM"
cp "$ROOT/assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp "$MODELLAR"/{en-ru-uk.tzf,uz.tzf,silero_vad.onnx} "$APP/Contents/Resources/"
# Oʻchirish skripti ilova ichida keladi — Sozlamalardagi «Удалить…» shu faylni
# koʻrsatadi (u sudo talab qiladi, ilova uni oʻzi bajarmaydi).
cp "$ROOT/scripts/uninstall.sh" "$APP/Contents/Resources/uninstall.sh"
chmod +x "$APP/Contents/Resources/uninstall.sh"
"$ROOT/scripts/litsenziyalar.sh" "$APP/Contents/Resources/Litsenziyalar.txt"
# Info.plist matnlari (mikrofon soʻrovi) — tillar boʻyicha.
for til in en ru; do
    mkdir -p "$APP/Contents/Resources/$til.lproj"
    cp "$SRC/lproj/$til/InfoPlist.strings" "$APP/Contents/Resources/$til.lproj/"
done

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>${NOM}</string>
    <key>CFBundleDisplayName</key><string>${NOM}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key><string>${KOTIB_VERSIYA}</string>
    <key>CFBundleShortVersionString</key><string>${KOTIB_VERSIYA}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleExecutable</key><string>${NOM}</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key><array><string>en</string><string>ru</string></array>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>NSMicrophoneUsageDescription</key><string>Voxly needs the microphone to turn your speech into text.</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key><string>Audio and video</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.audio</string>
                <string>public.movie</string>
            </array>
            <key>LSHandlerRank</key><string>Alternate</string>
        </dict>
    </array>
</dict>
</plist>
PLIST

# Login'da ishga tushirish uchun LaunchAgent (avtostart.swift). Label fayl nomi
# bilan bir xil boʻlishi SHART — SMAppService.agent(plistName:) shuni qidiradi.
mkdir -p "$APP/Contents/Library/LaunchAgents"
cat > "$APP/Contents/Library/LaunchAgents/${BUNDLE_ID}.autostart.plist" <<AGENT
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>${BUNDLE_ID}.autostart</string>
  <key>BundleProgram</key><string>Contents/MacOS/${NOM}</string>
  <key>ProgramArguments</key>
  <array>
    <string>Contents/MacOS/${NOM}</string>
    <string>--autostart</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><false/>
  <key>ProcessType</key><string>Interactive</string>
  <key>AssociatedBundleIdentifiers</key><array><string>${BUNDLE_ID}</string></array>
</dict></plist>
AGENT

# TCC (Accessibility/Mikrofon) ruxsati imzo KIMLIGIGA bogʻlanadi. Ad-hoc imzoda
# u cdhash'ga bogʻlanadi va har build'dan keyin tushib qoladi — shuning uchun
# Developer ID yoki doimiy mahalliy imzo (scripts/mahalliy-yigish.sh).
IDENT="${CODESIGN_IDENTITY:-}"
if [ -z "$IDENT" ]; then
    IDENT=$(security find-identity -v -p codesigning 2>/dev/null \
        | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1) || true
fi
if [ -n "$IDENT" ]; then
    echo "[3/3] Imzolash: $IDENT"
    SIGN_ARGS=(--force --timestamp=none --sign "$IDENT")
else
    echo "[3/3] Ad-hoc imzolash (sertifikat topilmadi)"
    echo "  DIQQAT: Accessibility ruxsati har build'dan keyin tushadi — scripts/mahalliy-yigish.sh" >&2
    SIGN_ARGS=(--force --sign -)
fi
xattr -cr "$APP" 2>/dev/null || true
codesign "${SIGN_ARGS[@]}" --entitlements "$SRC/entitlements.plist" "$APP" 2>/dev/null \
    || codesign "${SIGN_ARGS[@]}" "$APP"

echo "Tayyor: $APP  (versiya $KOTIB_VERSIYA)"
