#!/usr/bin/env bash
#
# Portativ Windows tarqatmasi (ZIP) — oʻrnatuvchisiz.
#
#   ./win/tools/zip-yasa.sh [x64|arm64]
#
# Natija: `dist/Voxly-<versiya>-win-<arch>-portable.zip`
#
# Ichida: `Voxly.exe` (bitta mustaqil fayl), `models\` (rus+ingliz, oʻzbek) va
# litsenziyalar. Ilova birinchi ishga tushganda hech narsa yuklamaydi.
#
# Nega ZIP: Inno Setup oʻrnatuvchisi faqat Windows'da yigʻiladi (`iscc.exe`),
# ZIP esa shu yerda.
#
# Cheklov: avtostart va Start menyusidagi yorliq YOʻQ (ularni oʻrnatuvchi
# qiladi). Avtostartni ilovaning oʻzi Sozlamalardan yoqadi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ARCH="${1:-x64}"
BUILD="$ROOT/win/build-$ARCH"
DIST="$ROOT/dist"

[ -f "$BUILD/Voxly.exe" ] || {
    echo "Voxly.exe topilmadi: $BUILD" >&2
    echo "Avval: ./win/build-mac.sh $ARCH" >&2
    exit 1
}

# Versiya — `VERSION` faylidan (yagona manba). app.rc ham uni CMake orqali oladi.
# shellcheck source=../../scripts/versiya.sh
source "$ROOT/scripts/versiya.sh"
VERSIYA="$KOTIB_VERSIYA"

NOM="Voxly-$VERSIYA-win-$ARCH-portable"
ISH="${TMPDIR:-/tmp}/$NOM"
rm -rf "$ISH"
mkdir -p "$ISH" "$DIST"

cp "$BUILD/Voxly.exe" "$BUILD/Litsenziyalar.txt" "$ISH/"
cp "$ROOT/LICENSE" "$ISH/LICENSE.txt"
mkdir "$ISH/models"
for f in en-ru-uk.tzf uz.tzf silero_vad.onnx; do
    cp "$BUILD/models/$f" "$ISH/models/"
done

# README — rus/ingliz (Windows Notepad UTF-8 ni oʻzi taniydi, CRLF bilan).
cat > "$ISH/README.txt" <<'TXT'
Voxly — офлайн-диктовка для Windows (портативная версия)
=========================================================

ЗАПУСК
  1. Распакуйте архив целиком: правая кнопка → «Извлечь всё».
     Не запускайте программу прямо из архива: рядом с Voxly.exe должна
     лежать папка models.
  2. Дважды нажмите Voxly.exe. Значок Voxly появится в правом нижнем углу
     (рядом с часами; если его не видно, нажмите стрелку ^).
  Если Windows пишет «Windows защитил ваш компьютер»: «Подробнее» →
  «Выполнить в любом случае» (программа пока без цифровой подписи).
  Интернет не нужен: всё для распознавания уже внутри.

НАСТРОЙКИ
  «Язык речи»: русский, английский или узбекский.
  «Имена и слова»: через запятую имена и названия, которые вы часто
  говорите. Voxly будет узнавать их и писать именно так.

МИКРОФОН
  В Настройках обязательно выберите свой микрофон. Иногда по умолчанию
  стоит «Stereo Mix» — он записывает звук компьютера, а не ваш голос.

ДИКТОВКА
  Поставьте курсор туда, где нужен текст (Telegram, браузер, Word),
  нажмите Ctrl+Alt+D, говорите, нажмите Ctrl+Alt+D ещё раз.

ТРЕБОВАНИЯ
  Windows 10 (1809+) или 11, 64-bit; 4 ГБ RAM; ~100 МБ на диске.
  Видеокарта не нужна.

ЕСЛИ У ВАС БЫЛА ВЕРСИЯ 1.2
  Закройте её (значок у часов → «Выйти») и запустите новую. Настройки и
  история сохранятся. Папку %LOCALAPPDATA%\Voxly\models со старой моделью
  (550 МБ и больше) можно удалить: новая версия ей не пользуется.

-----------------------------------------------------------------

Voxly — offline dictation for Windows (portable)

START
  1. Extract the whole archive (right-click -> "Extract All"). Don't run the
     app from inside the ZIP: the models folder must sit next to Voxly.exe.
  2. Double-click Voxly.exe. The Voxly icon appears near the clock (click the
     ^ arrow if hidden). If Windows says "Windows protected your PC":
     "More info" -> "Run anyway" (the app is not signed yet).
  No internet needed: the speech models are already inside.

SETTINGS
  "Speech language": Russian, English or Uzbek.
  "Names and words": comma-separated names you often say. Voxly will
  recognize them and spell them exactly like that.

MICROPHONE
  Pick your microphone in Settings ("Stereo Mix" records computer sound).

DICTATION
  Put the cursor where the text should go, press Ctrl+Alt+D, speak,
  press Ctrl+Alt+D again.

Author: Farkhod Nomonov — https://farhod-nomonov.netlify.app
Licenses: LICENSE.txt, Litsenziyalar.txt
TXT
# Notepad uchun CRLF.
perl -pi -e 's/\n/\r\n/' "$ISH/README.txt"

# `ditto` HFS metadata qoʻshmaydi va Windows'da `__MACOSX` chiqmaydi.
rm -f "$DIST/$NOM.zip"
(cd "$(dirname "$ISH")" && ditto -c -k --sequesterRsrc --keepParent "$NOM" "$DIST/$NOM.zip")

echo "Tayyor: dist/$NOM.zip"
unzip -l "$DIST/$NOM.zip" | tail -20
