#!/bin/bash
# Voxly — bir buyruqli o'rnatuvchi (macOS 13+, Apple Silicon va Intel).
#   ./setup.sh        # tinyasr va modellar → ilova
#
# Dvigatel aniq commit'ga pinlangan (`scripts/bogliqliklar.env`), modellar
# sha256 bilan tekshiriladi. Windows build'i uchun — `win/build-mac.sh`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
echo "==> Voxly o'rnatilmoqda"

# 1) Talablar
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Xcode Command Line Tools kerak. O'rnatish: xcode-select --install" >&2; exit 1
fi
if ! command -v cargo >/dev/null 2>&1 && [ ! -x "$HOME/.cargo/bin/cargo" ]; then
    echo "Rust kerak (nutq dvigateli shu tilda). O'rnatish: https://rustup.rs" >&2; exit 1
fi

# 2) Dvigatel, modellar va ilova — hammasini build.sh oladi va yigʻadi.
bash "$ROOT/src/build.sh"

# 3) Avto-ishga tushish
# setup.sh endi oʻz LaunchAgent'ini OʻRNATMAYDI. Ilova login'da ishga tushishni
# .app ichidagi LaunchAgent orqali (SMAppService) oʻzi boshqaradi — birinchi
# ishga tushishda roʻyxatdan oʻtadi. Ikkita agent qolsa login'da ikki nusxa
# yonardi, shuning uchun eskisi bor boʻlsa olib tashlanadi.
ESKI_PLIST="$HOME/Library/LaunchAgents/com.rubaistt.dictation.plist"
if [ -f "$ESKI_PLIST" ]; then
    launchctl bootout "gui/$(id -u)" "$ESKI_PLIST" 2>/dev/null || true
    rm -f "$ESKI_PLIST"
    echo "==> Eski LaunchAgent olib tashlandi (ilova endi buni oʻzi boshqaradi)"
fi

echo ""
echo "✅ O'rnatildi: ~/Applications/Voxly.app — menyu-barda ikonka paydo boʻladi."
echo ""
echo "Oxirgi qadam — Accessibility ruxsati (matnni kursor turgan joyga qoʻyish uchun):"
echo "  System Settings → Privacy & Security → Accessibility → Voxly ni yoqing"
echo ""
echo "Har yigʻishda ruxsat tushib qolmasligi uchun keyingi build'larni"
echo "  ./scripts/mahalliy-yigish.sh  bilan qiling (doimiy mahalliy imzo)."
