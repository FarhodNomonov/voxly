# Voxly — Windows

[Русский ↓](#voxly--windows-по-русски)

Offline dictation for Windows. Press **Ctrl+Alt+D** in any app, speak, press
again, and the text appears where your cursor is. Speech is recognized on your
PC by the same engine as on macOS ([tinyasr](https://github.com/dkaraush/tinyasr)).
The app goes online only for requests made with your own AI API key, if you add
one. No telemetry, no update pings.

| | |
|---|---|
| OS | Windows 10 1809 (build 17763) or Windows 11, 64-bit (x64 and ARM64) |
| RAM | 4 GB |
| GPU | not needed |
| Disk | about 100 MB, models included |

**Install:** extract the whole ZIP and start `Voxly.exe` from the extracted
folder. The `models` folder must stay next to it.

## Build from macOS

Everything is cross-compiled on a Mac with [llvm-mingw](https://github.com/mstorsjo/llvm-mingw);
a Windows machine or VM is only needed to run it.

```bash
rustup target add x86_64-pc-windows-gnullvm aarch64-pc-windows-gnullvm   # once
./win/build-mac.sh              # x64
./win/build-mac.sh hammasi      # x64 and ARM64
./win/tools/zip-yasa.sh x64     # dist/Voxly-<version>-win-x64-portable.zip
```

The other one-time requirements (llvm-mingw, ninja, cmake) are printed by the
script. Output: `win/build-<arch>/Voxly.exe`, one self-contained file, with the
`models` folder next to it.

Tests: `./win/tests/mac/hammasi.sh` on macOS (pure-logic subset); the full suite
is `voxly-testlar.exe`, run it on Windows. `rubai-cli.exe a.wav --til ru` checks
the speech core without the UI. CI runs both on a real Windows machine
(`win/tests/windows-sinov.ps1`).

The installer (Inno Setup, `win/installer/rubai.iss`) is built inside a Windows
VM with `./win/tools/ornatuvchi-yasa.sh`; result:
`dist/Voxly-<version>-win-setup.exe`. `win/build.ps1` is the old MSVC path for
whisper.cpp and does not build 1.3.

## Where data lives

| What | Where |
|---|---|
| Settings, history, documents | `%APPDATA%\Voxly\` |
| Log, unsaved audio | `%LOCALAPPDATA%\Voxly\` |
| Speech models | `models\` next to `Voxly.exe` |
| AI API key | Windows Credential Manager (`Voxly.llm.<provider>`) |

`%LOCALAPPDATA%\Voxly\models` may still hold Whisper models downloaded by
version 1.2 (550 MB and more). Version 1.3 does not use them; delete the folder
if you like.

---

## Voxly — Windows (по-русски)

Офлайн-диктовка для Windows. Нажмите **Ctrl+Alt+D** в любом приложении,
говорите, нажмите ещё раз — текст появится там, где курсор. Речь распознаётся
на вашем компьютере тем же движком, что и на Mac. В сеть программа выходит
только для запросов с вашим собственным AI-ключом, если вы его добавили.

Требования: Windows 10 1809+ или Windows 11, 64-бит; 4 ГБ ОЗУ; около 100 МБ на
диске. Видеокарта не нужна.

**Установка:** распакуйте архив целиком и запустите `Voxly.exe` из распакованной
папки. Папка `models` должна лежать рядом.

Сборка на macOS — `./win/build-mac.sh`, архив — `./win/tools/zip-yasa.sh x64`.
Настройки и история — `%APPDATA%\Voxly\`, лог — `%LOCALAPPDATA%\Voxly\`,
API-ключ — в Диспетчере учётных данных Windows. Папку
`%LOCALAPPDATA%\Voxly\models` со старой моделью Whisper можно удалить.

## License

GPL-3.0-or-later. Voxly is a fork of [Kotib](https://github.com/MuhammadMirrr/kotib)
by Muhammad Mirqobilov (MIT, see `LICENSE.Kotib-MIT`). Everything else is listed
in `THIRD_PARTY_NOTICES.md`.
