#!/usr/bin/env bash
#
# Ilova bilan tarqatiladigan `Litsenziyalar.txt` ni yasaydi: Voxly litsenziyasi,
# `THIRD_PARTY_NOTICES.md` (jadval) va har bir statik ulangan / birga
# tarqatiladigan komponentning TOʻLIQ litsenziya matni — pinlangan manbalarning
# oʻz LICENSE fayllaridan. Matnlar qoʻlda koʻchirilmaydi: bogʻliqlik yangilansa,
# fayl ham oʻzi yangilanadi.
#
#   ./scripts/litsenziyalar.sh <chiqish-fayli>        # macOS: tinyasr + modellar
#   ./scripts/litsenziyalar.sh <chiqish-fayli> win    # Windows: + LLVM/mingw ish vaqti kutubxonalari
#
# `src/build.sh` (→ Contents/Resources) va `win/build-mac.sh` (→ exe yonida)
# chaqiradi. Oflayn tarjimon (CTranslate2, SentencePiece, NLLB) ikkala platformadan olib tashlangan. Manba yetishmasa — xato: litsenziyasiz binar tarqatilmasin.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHIQISH="${1:?Ishlatish: $0 <chiqish-fayli> [win]}"
# shellcheck source=bogliqliklar.env
source "$ROOT/scripts/bogliqliklar.env"
WIN=0
[ "${2:-}" = "win" ] && WIN=1

# Sarlavha va fayl — tartib bilan. Yoʻl ROOT ga nisbatan.
BOLIMLAR=(
    "Voxly — GNU GPL v3 (tinyasr ham / also tinyasr)|LICENSE"
    "Kotib — Voxly asosi / the project Voxly is based on|LICENSE.Kotib-MIT"
)

for b in "${BOLIMLAR[@]}"; do
    f="$ROOT/${b#*|}"
    [ -f "$f" ] || { echo "Xato: litsenziya fayli yoʻq: ${b#*|} (avval ./setup.sh)" >&2; exit 1; }
done

{
    echo "VOXLY — LITSENZIYALAR / LICENSES"
    echo "================================"
    echo
    cat "$ROOT/THIRD_PARTY_NOTICES.md"
    for b in "${BOLIMLAR[@]}"; do
        echo
        echo
        echo "────────────────────────────────────────────────────────────────"
        echo "${b%%|*}"
        echo "────────────────────────────────────────────────────────────────"
        echo
        cat "$ROOT/${b#*|}"
    done
    # Litsenziyasi alohida faylda emas, manba sarlavhasida turganlar (faqat Windows).
    if [ "$WIN" = 1 ]; then
        echo
        echo
        echo "────────────────────────────────────────────────────────────────"
        echo "LLVM libc++ / libunwind, mingw-w64 (faqat Windows)"
        echo "────────────────────────────────────────────────────────────────"
        echo
        echo "Apache License v2.0 with LLVM Exceptions — https://llvm.org/LICENSE.txt"
        echo "mingw-w64 runtime — https://sourceforge.net/p/mingw-w64/mingw-w64/ci/master/tree/COPYING"
        echo
    fi
    echo
    echo "────────────────────────────────────────────────────────────────"
    echo "Modellar / Models"
    echo "────────────────────────────────────────────────────────────────"
    echo
    echo "tinyasr en-ru-uk, uz — GNU GPL v3 or later — https://github.com/dkaraush/tinyasr/tree/$TINYASR_COMMIT/models"
    echo "  YODAS v3 (ESPnet, CC BY 3.0) asosida oʻrgatilgan / trained primarily on YODAS v3"
    echo
    echo "────────────────────────────────────────────────────────────────"
    echo "Silero VAD (ilova bilan birga / bundled)"
    echo "  https://github.com/snakers4/silero-vad"
    echo "────────────────────────────────────────────────────────────────"
    echo
    # MIT matni Kotib LICENSE'idagi bilan bir xil — faqat mualliflik qatori boshqa.
    sed 's/^Copyright.*/Copyright (c) 2020-present Silero Team/' "$ROOT/LICENSE.Kotib-MIT"
} > "$CHIQISH"
