#!/bin/bash
# Boshqa Mac'lar uchun arxiv: universal ilova (Intel + Apple Silicon) va
# oʻrnatish yoʻriqnomasi → dist/Voxly-<versiya>-mac-universal.zip
#
# Imzo — mahalliy (`mahalliy-yigish.sh`), Apple notarizatsiyasi YOʻQ: birinchi
# ochishda macOS toʻsadi, foydalanuvchi ruxsatni qoʻlda beradi (yoʻriqnomada).
# Ad-hoc emas, chunki doimiy imzoda ruxsatlar keyingi versiyada ham saqlanadi.
#
#   ./scripts/mac-zip.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=versiya.sh
source "$ROOT/scripts/versiya.sh"
NOM="Voxly-$KOTIB_VERSIYA-mac-universal"
ISH="$(mktemp -d)"
trap 'rm -rf "$ISH"' EXIT
mkdir -p "$ISH/$NOM" "$ROOT/dist"
APP="$ISH/$NOM/Voxly.app"

UNIVERSAL=1 APP_OUT="$APP" "$ROOT/scripts/mahalliy-yigish.sh"

for a in x86_64 arm64; do
    lipo "$APP/Contents/MacOS/Voxly" -verify_arch "$a" || { echo "Xato: $a yoʻq" >&2; exit 1; }
done
codesign --verify --strict "$APP"

cat > "$ISH/$NOM/Прочтите.txt" <<'TXT'
Voxly для Mac (macOS 13 и новее, Intel и Apple Silicon)

УСТАНОВКА
1. Перетащите Voxly.app в папку «Программы» и откройте.
2. macOS напишет, что не может проверить программу: у Voxly пока нет платной
   подписи Apple. Нажмите «Готово», откройте Системные настройки →
   Конфиденциальность и безопасность, внизу нажмите «Всё равно открыть».
3. Разрешите микрофон и Универсальный доступ: без него текст не вставится
   в другие программы.

ДИКТОВКА
Поставьте курсор туда, где нужен текст, нажмите ⌃⌥D, говорите, нажмите
ещё раз. Клавишу, язык речи и список «Имена и слова» можно сменить в
настройках. Интернет не нужен.

Исходный код и лицензия (GPL-3.0): https://github.com/FarhodNomonov/voxly

-----------------------------------------------------------------

Voxly for Mac (macOS 13 or newer, Intel and Apple Silicon)

1. Drag Voxly.app to Applications and open it.
2. macOS will say it can't verify the app (it isn't notarized yet). Click Done,
   then System Settings → Privacy & Security → Open Anyway.
3. Allow the microphone and Accessibility (needed to insert text into other apps).

Put the cursor where the text should go, press ⌃⌥D, speak, press again.
TXT

rm -f "$ROOT/dist/$NOM.zip"
(cd "$ISH" && ditto -c -k --keepParent "$NOM" "$ROOT/dist/$NOM.zip")
echo "Tayyor: dist/$NOM.zip ($(du -h "$ROOT/dist/$NOM.zip" | cut -f1 | tr -d ' '))"
