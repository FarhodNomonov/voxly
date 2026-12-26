#!/usr/bin/env bash
#
# Nutq dvigateli ikkala platformada bir xil sozlanganmi.
#
#   ./win/tests/mac/parametr-tekshir.sh
#
# Dvigatel ustidagi shim (`src/nutq_bridge.c`) va matn qoidalari
# (`src/nutq_matn.c`) — YAGONA fayllar: macOS (`src/build.sh`) ham, Windows
# (`win/CMakeLists.txt`) ham shularni kompilyatsiya qiladi. Skript tekshiradi:
#   • Windows umumiy fayllarni oladi, `win/core/` da nusxa yoʻq;
#   • model fayllari va til kodlari `src/model_tanlov.swift` bilan bir xil;
#   • model fayllari `scripts/bogliqliklar.env` da pinlangan.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
WINH="$ROOT/win/core/model_tanlov.h"
MAC="$ROOT/src/model_tanlov.swift"

xato=0
yaxshi() { echo "✓ $*"; }
yomon() { echo "✗ $*" >&2; xato=1; }

for f in nutq_bridge nutq_matn; do
    if [ -e "$ROOT/win/core/$f.c" ]; then
        yomon "win/core/$f.c — nusxa; umumiy fayl src/$f.c"
    elif grep -q "UMUMIY_SRC}/$f.c" "$ROOT/win/CMakeLists.txt" && grep -q "$f" "$ROOT/src/build.sh"; then
        yaxshi "src/$f.c ikkala build'da"
    else
        yomon "src/$f.c build'lardan birida yoʻq"
    fi
done

# Qoʻshtirnoq ichidagi model fayllari va til kodlari — ikkala faylda bir xil.
ajrat() { { grep -vE '^[[:space:]]*(//|#)' "$1" || true; } | grep -oE '"[^"]+"' | grep -E "$2" | sort -u; }
for naqsh in '\.(tzf|onnx)"' '^"(ru|en|uz-[A-Za-z-]+)"$'; do
    w="$(ajrat "$WINH" "$naqsh" || true)"
    m="$(ajrat "$MAC" "$naqsh" || true)"
    if [ -n "$w" ] && [ "$w" = "$m" ]; then
        yaxshi "bir xil: $(echo "$w" | tr '\n' ' ')"
    else
        yomon "farq: Windows [$(echo "$w" | tr '\n' ' ')] macOS [$(echo "$m" | tr '\n' ' ')]"
    fi
done

while read -r f; do
    f="${f//\"/}"
    if grep -qF "$f" "$ROOT/scripts/bogliqliklar.env" "$ROOT/scripts/bogliqliklar.sh"; then
        yaxshi "$f pinlangan"
    else
        yomon "$f scripts/bogliqliklar.* da yoʻq"
    fi
done < <(ajrat "$WINH" '\.(tzf|onnx)"')

exit "$xato"
