#!/usr/bin/env bash
#
# Windows build'ini macOS'da bitta buyruq bilan yigʻadi (cross-compile).
#
#   ./win/build-mac.sh              — x64 (foydalanuvchilar uchun)
#   ./win/build-mac.sh arm64        — ARM64
#   ./win/build-mac.sh hammasi      — ikkalasi
#
# Natija: `win/build-<arch>/Voxly.exe` — bitta mustaqil fayl (DLL'larsiz) va
# yonida `models\` (nutq modellari). Tarqatiladigan arxiv — `win/tools/zip-yasa.sh`.
#
# Dvigatel (tinyasr) va modellari — macOS bilan AYNI commit
# (`scripts/bogliqliklar.env`), skript ularni oʻzi oladi.
#
# **Har bir yigʻish ataylab `nice -n 10 … -j4` bilan cheklangan**: cheklovsiz
# `-j` bu mashinani (16 GB) qotirgan.
#
# Muhit oʻzgaruvchisi (ixtiyoriy):
#   TOOLCHAIN   llvm-mingw papkasi (standart: ~/Developer/.toolchains/
#               llvm-mingw-<LLVM_MINGW_VERSIYA>-ucrt-macos-universal)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=../scripts/bogliqliklar.sh
source "$ROOT/scripts/bogliqliklar.sh"

TC="${TOOLCHAIN:-$HOME/Developer/.toolchains/llvm-mingw-${LLVM_MINGW_VERSIYA}-ucrt-macos-universal}"
# CMake toolchain fayllari (`win/cmake/llvm-mingw.cmake`) shu oʻzgaruvchidan
# oʻqiydi — skript va CMake bir xil toolchain'ni koʻrsin.
export TOOLCHAIN="$TC"
MODELLAR="$ROOT/tinyasr-modellar"

ARCHLAR=()
for a in "$@"; do
    case "$a" in
        x64|arm64) ARCHLAR+=("$a") ;;
        hammasi)   ARCHLAR=(x64 arm64) ;;
        *) echo "Nomaʼlum argument: $a" >&2; exit 2 ;;
    esac
done
[ ${#ARCHLAR[@]} -eq 0 ] && ARCHLAR=(x64)

# ---------------------------------------------------------------- tekshiruv

if [ ! -d "$TC" ]; then
    cat >&2 <<XATO
llvm-mingw topilmadi: $TC

Oʻrnatish (bir marta):
  mkdir -p ~/Developer/.toolchains && cd ~/Developer/.toolchains
  curl -fL -O https://github.com/mstorsjo/llvm-mingw/releases/download/${LLVM_MINGW_VERSIYA}/llvm-mingw-${LLVM_MINGW_VERSIYA}-ucrt-macos-universal.tar.xz
  tar xf llvm-mingw-${LLVM_MINGW_VERSIYA}-ucrt-macos-universal.tar.xz
Boshqa joyda boʻlsa: TOOLCHAIN=<papka> ./win/build-mac.sh
XATO
    exit 1
fi
for vosita in ninja cmake; do
    command -v "$vosita" >/dev/null || { echo "$vosita topilmadi (brew install $vosita yoki pip3 install --user $vosita)" >&2; exit 1; }
done

qadam() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

tinyasr_tayyorla "$ROOT/tinyasr"
tinyasr_modellari "$MODELLAR"
# Ikonka gitignore'da — `assets/icon_1024.png` dan yasaladi.
[ -f win/res/AppIcon.ico ] || "$ROOT/win/tools/make_icon.sh"

for arch in "${ARCHLAR[@]}"; do
    qadam "tinyasr — $arch"
    uch=x86_64; [ "$arch" = arm64 ] && uch=aarch64
    lib="$(tinyasr_yig "$ROOT/tinyasr" "$uch-pc-windows-gnullvm")"

    qadam "Voxly — $arch"
    papka="win/build-$arch"
    cmake -S win -B "$papka" -G Ninja \
        -DCMAKE_TOOLCHAIN_FILE="$ROOT/win/cmake/toolchain-win-${arch}.cmake" \
        -DCMAKE_BUILD_TYPE=Release \
        -DTINYASR_INCLUDE="$ROOT/tinyasr/include" -DTINYASR_LIB="$lib"
    nice -n 10 cmake --build "$papka" -j4

    mkdir -p "$papka/models"
    cp -f "$MODELLAR"/{en-ru-uk.tzf,uz.tzf,silero_vad.onnx} "$papka/models/"
    # Uchinchi tomon litsenziyalari — tray menyusidagi «Лицензии…» ochadi.
    "$ROOT/scripts/litsenziyalar.sh" "$papka/Litsenziyalar.txt" win

    # Tizimda yoʻq DLL'ga bogʻlanib qolsa ilova toza Windows'da UMUMAN
    # ochilmaydi va buni bu yerda hech kim sezmaydi — shuning uchun tekshiramiz.
    begona="$("$TC/bin/llvm-readobj" --coff-imports "$papka/Voxly.exe" | sed -n 's/^ *Name: //p' \
        | grep -iE '^(lib|vcruntime|msvcp|vcomp|vulkan)' || true)"
    [ -z "$begona" ] || { echo "Xato: Voxly.exe tashqi DLL talab qiladi: $begona" >&2; exit 1; }
done

qadam "Tayyor"
for arch in "${ARCHLAR[@]}"; do
    echo "  win/build-$arch/Voxly.exe"
    echo "  win/build-$arch/voxly-testlar.exe   (Windows'da ishga tushiring)"
done
