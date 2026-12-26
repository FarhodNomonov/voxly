# Voxly

**Offline dictation for macOS and Windows.** Press a hotkey in any app, speak, and the text
appears where your cursor is: Telegram, a browser, Notes, a code editor. Speech
is recognized on your computer. No audio leaves the computer and no internet is needed.

[Русский ↓](#voxly--по-русски)

| | |
|---|---|
| Platform | macOS 13 Ventura or newer (Apple Silicon and Intel), Windows 10 1809+ / 11 ([details](win/README.md)) |
| Languages | Russian (Cyrillic), English, Uzbek |
| Default hotkey | **⌃⌥D** (Windows: **Ctrl+Alt+D**): press to start, press again to stop |
| Interface | Russian / English (Settings → Interface language) |
| Model | [tinyasr](https://github.com/dkaraush/tinyasr), inside the app (80 MB in total, nothing to download) |

---

## Features

- **Works everywhere.** A global hotkey types the text into whatever field has
  focus, either by pasting through the clipboard (fast, the clipboard is restored
  afterwards) or by typing it character by character.
- **Fixed output language.** Choose the speech language in Settings. In Russian
  mode speech is written in Cyrillic, even if you slip into English words.
  Brand names such as YouTube or Google Chrome may keep their usual Latin
  spelling.
- **Names and words.** List your names, brands and terms in Settings, and Voxly
  listens for them and spells them your way, Russian case endings included.
- **Fully offline.** The model is part of the app. There are no
  accounts, no telemetry and no update pings.
- **Files.** Drop an audio or video file to get a full transcript. Long files
  are split at pauses (Silero VAD) and processed in pieces: 11 minutes of speech
  take about 15 seconds.
- **Optional AI actions.** With your own API key you can clean up, summarize,
  extract key points, write meeting minutes, shorten or expand a transcript, or
  run a custom request. Without a key the app works fully. No key ships with it.
- **Dictation history.** Recent dictations stay in the main window, one click
  to copy.
- **Light on resources.** It lives in the menu bar, and the model is unloaded
  from RAM after 3 minutes without use.

## Speed

Measured on an Intel i7-9750H (6 cores, 2019 MacBook Pro), CPU only, with the
time counted from the end of speech to the finished text:

| Phrase length | Voxly 1.3 (tinyasr) | Voxly 1.2 (Whisper) |
|---|---|---|
| 1.5 s | 0.06 s | 3.0 s |
| 5–7 s | 0.14–0.17 s | 3.3 s |
| 18–20 s | 0.65 s | 7.3 s |

The trade-off: Whisper large-v3-turbo is more accurate on Russian. By the
tinyasr author's own table (average of five test sets) it makes 7.9 % word
errors against 9.6 % for tinyasr. The «Names and words» list closes part of that
gap for your own vocabulary.

To check real-world speed on your Mac, every dictation is logged:

```bash
grep 'stt:' ~/Library/Logs/Voxly.log | tail
# stt: ovoz=4.2s ishlov=0.1s    ← 4.2 s of audio, 0.1 s processing
```

## Installation (from source)

You need the Xcode Command Line Tools (`xcode-select --install`) and
[Rust](https://rustup.rs).

```bash
git clone https://github.com/FarhodNomonov/voxly.git
cd voxly
./setup.sh                    # speech engine and models → app
```

The first build takes about a minute and a half. The app ends up in
`~/Applications/Voxly.app`; move it to `/Applications` if you like.

### Permissions

On first launch macOS asks for:

1. **Microphone**, to record speech.
2. **Accessibility**, to insert text into other apps:
   System Settings → Privacy & Security → Accessibility → enable Voxly.

macOS ties these permissions to the app's signature. An ad-hoc signed build
loses them after every rebuild, so build with a stable local signature:

```bash
./scripts/mahalliy-yigish.sh  # creates a local "Kotib Local Signing" certificate once
```

That signature only works on your own Mac. Distributing the app needs a
Developer ID certificate and notarization. The packaging script
(`scripts/release.sh` → `make_pkg.sh`) is still the original Kotib one and has
not been adapted to Voxly yet.

### Uninstall

Settings → «Удалить Voxly…» copies the command for you, or run it yourself:

```bash
sudo ./scripts/uninstall.sh               # app, settings, permissions, old Whisper models
```

## Privacy

- Audio is processed in memory on your Mac and is never sent anywhere.
- The only network requests go to the AI provider you chose, if you set one up,
  with your own key, for the actions you run.
- Your data lives in `~/Library/Application Support/Voxly` and the log in
  `~/Library/Logs/Voxly.log`. The log records timings and errors, not
  transcripts.

## Development

```bash
./src/build.sh                     # rebuild the app only → ~/Applications/Voxly.app
./scripts/mahalliy-yigish.sh       # the same, with the stable local signature
./src/test.sh                      # pure-logic Swift tests (seconds) + version check
./scripts/nutq-sinov.sh ru "" matn a.wav   # the speech core on WAV files, without the app
./scripts/mac-zip.sh               # dist/Voxly-<version>-mac-universal.zip (Intel + Apple Silicon)
./win/build-mac.sh && ./win/tools/zip-yasa.sh x64   # the Windows archive
```

| Path | What it holds |
|---|---|
| `src/` | The macOS app: Swift/AppKit plus a C bridge to tinyasr (`nutq_bridge.c`, `nutq_matn.c`) |
| `src/ui_tili.swift` | Interface language: every string is `tr("русский", "English")` |
| `src/model_tanlov.swift` | Speech languages and their models |
| `src/yollar.swift` | All user-data paths, plus migration from Kotib |
| `tests/` | Tests, registered in `tests/test_ruyxat.swift` |
| `scripts/` | Build, signing, uninstall and license scripts |
| `scripts/bogliqliklar.env` | Pinned versions of tinyasr, its models and the Windows dependencies |
| `win/` | The Windows version: C++20/Win32 on the same engine and C bridge |

Code comments and logs are in Uzbek, inherited from the original project.
`AGENTS.md` has the detailed engineering notes.

## Status and plans

- [x] Russian/English recognition, Cyrillic output in Russian mode
- [x] Russian/English interface
- [x] New engine: tinyasr instead of Whisper, models inside the app
- [x] Personal list of names and words
- [x] Translator, auto-updater, telemetry and donation window removed
- [ ] Developer ID signing and notarization
- [ ] Subscription and licensing
- [ ] Measurements on Apple Silicon
- [x] The same engine and the names list in the Windows version

## License and credits

Voxly is free software under the [GNU GPL v3 or later](LICENSE): the speech
engine requires it. If you distribute Voxly or a modified version, you must
offer its source code under the same licence.

Voxly is a fork of [Kotib](https://github.com/MuhammadMirrr/kotib) by
Muhammad Mirqobilov. The original MIT notice stays in
[LICENSE.Kotib-MIT](LICENSE.Kotib-MIT).

- [tinyasr](https://github.com/dkaraush/tinyasr), engine and models: GPL-3.0-or-later.
  The Uzbek model was trained in collaboration with [kotib.ai](https://kotib.ai/)
- [Silero VAD](https://github.com/snakers4/silero-vad): MIT

The full list is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

# Voxly — по-русски

**Офлайн-диктовка для macOS и Windows.** Нажимаете клавишу в любом приложении, говорите,
и текст появляется там, где стоит курсор. Распознавание идёт на вашем компьютере:
звук никуда не отправляется, интернет не нужен. Про Windows-версию —
[win/README.md](win/README.md).

## Что умеет

- **Работает везде**: Telegram, браузер, Заметки, редактор кода. Клавиша по
  умолчанию **⌃⌥D**: нажали, сказали, нажали ещё раз. Её можно сменить в
  настройках.
- **Язык речи выбирается в настройках**: русский, английский или узбекский.
  В русском режиме речь пишется кириллицей. Названия вроде YouTube или
  Google Chrome могут остаться латиницей.
- **Имена и слова**: впишите в настройках свои имена, названия и термины, и
  Voxly будет узнавать их в речи и писать правильно, в том числе в падежах.
- **Файлы**: перетащите аудио или видео и получите полную расшифровку.
  11 минут речи обрабатываются примерно за 15 секунд.
- **ИИ-действия** (по желанию, со своим API-ключом): почистить текст, сделать
  краткое содержание, ключевые пункты или протокол встречи, сократить или
  расширить текст, свой запрос.
- **Интерфейс** на русском и английском: Настройки → «Язык интерфейса».
- Живёт в строке меню. Через 3 минуты простоя модель выгружается из памяти.

## Скорость

Замеры на Intel i7-9750H (MacBook Pro 2019, только процессор). Время считается
от конца фразы до готового текста:

| Длина фразы | Voxly 1.3 (tinyasr) | Voxly 1.2 (Whisper) |
|---|---|---|
| 1,5 с | 0,06 с | 3,0 с |
| 5–7 с | 0,14–0,17 с | 3,3 с |
| 18–20 с | 0,65 с | 7,3 с |

Чем платим: на русском Whisper large-v3-turbo точнее. По таблице автора tinyasr
(среднее пяти наборов) у него 7,9 % ошибок в словах против 9,6 %. Список «Имена
и слова» закрывает часть этой разницы на вашей лексике.

Проверить реальную скорость на своём Mac:

```bash
grep 'stt:' ~/Library/Logs/Voxly.log | tail
# stt: ovoz=4.2s ishlov=0.1s   ← 4,2 с звука, 0,1 с обработки
```

## Установка из исходников

```bash
xcode-select --install          # если ещё не стоят инструменты разработчика
                                # и Rust: https://rustup.rs
git clone https://github.com/FarhodNomonov/voxly.git
cd voxly
./setup.sh                      # движок и модели → приложение
./scripts/mahalliy-yigish.sh    # пересборка с постоянной локальной подписью
```

После первого запуска разрешите доступ к **микрофону** и к **универсальному
доступу**: Системные настройки → Конфиденциальность и безопасность →
Универсальный доступ → Voxly. Без универсального доступа текст не вставится в
другие приложения.

Пересобирайте через `scripts/mahalliy-yigish.sh`, а не через голый
`src/build.sh`: иначе macOS сбрасывает разрешения после каждой сборки.

Удаление: Настройки → «Удалить Voxly…» или `sudo ./scripts/uninstall.sh`.

## Конфиденциальность

Звук обрабатывается в памяти и никуда не уходит. В сеть приложение ходит только
к ИИ-провайдеру, если вы сами его подключили, с вашим ключом. В лог (`~/Library/Logs/Voxly.log`) пишется время обработки и
ошибки, но не тексты.

## Лицензия

Voxly — свободная программа под [GNU GPL v3 или новее](LICENSE): этого требует
движок распознавания. Если распространяете Voxly или свою версию, исходный код
должен быть открыт под той же лицензией.

Voxly — форк проекта [Kotib](https://github.com/MuhammadMirrr/kotib) (Мухаммад
Миркабилов). Исходная лицензия MIT хранится в
[LICENSE.Kotib-MIT](LICENSE.Kotib-MIT). Модели и библиотеки перечислены в
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
