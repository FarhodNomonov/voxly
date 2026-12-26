#!/bin/bash
# Nutq yadrosini ilovasiz sinaydi — ilovadagi aynan shu koʻprik, WAV ustida
# (16 kHz, mono, 16 bit). Avval `src/build.sh` (dvigatel va modellar uchun).
#   ./scripts/nutq-sinov.sh ru "Улугбек, Voxly" matn a.wav b.wav   # diktovka yoʻli
#   ./scripts/nutq-sinov.sh ru "" gap uzun.wav                     # fayl yoʻli
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=bogliqliklar.sh
source "$ROOT/scripts/bogliqliklar.sh"
OUT="$ROOT/tests/.build"
mkdir -p "$OUT"
LIB="$(tinyasr_yig "$ROOT/tinyasr" "$(uname -m | sed s/arm64/aarch64/)-apple-darwin")"
clang -O2 -Wall -Wextra -I"$ROOT/src" -I"$ROOT/tinyasr/include" "$ROOT/tests/nutq_cli.c" \
    "$ROOT/src/nutq_bridge.c" "$ROOT/src/nutq_matn.c" "$LIB" -o "$OUT/nutq_cli"
"$OUT/nutq_cli" "$ROOT/tinyasr-modellar" "$@"
