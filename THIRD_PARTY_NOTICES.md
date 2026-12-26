# Third-party notices

Voxly is built on the open-source software and models below. Their full license
texts ship with the app in `Voxly.app/Contents/Resources/Litsenziyalar.txt`
(Settings → «Лицензии…» / «Licenses…»). The file is generated at build time by
`scripts/litsenziyalar.sh` from the LICENSE files of the pinned sources.

## macOS app

### Models

All three files ship inside the app (`Contents/Resources`), nothing is downloaded.

| Model | License | Used for | Notes |
|---|---|---|---|
| [tinyasr `en-ru-uk`](https://github.com/dkaraush/tinyasr) | GPL-3.0-or-later | Russian and English speech recognition | 38 MB |
| [tinyasr `uz`](https://github.com/dkaraush/tinyasr) | GPL-3.0-or-later | Uzbek speech recognition | 39 MB. Trained in collaboration with [kotib.ai](https://kotib.ai/) |
| [Silero VAD](https://github.com/snakers4/silero-vad) by Silero Team | MIT | Speech detection | 2 MB |

The tinyasr models were trained primarily on
[YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (ESPnet,
[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)).

### Software

| Component | License | Used for |
|---|---|---|
| [tinyasr](https://github.com/dkaraush/tinyasr) | GPL-3.0-or-later | Speech recognition engine, statically linked |
| Apple AVFoundation, AppKit | Apple SDK | System frameworks, not redistributed |

The exact tinyasr commit is `TINYASR_COMMIT` in `scripts/bogliqliklar.env`.
Voxly changes one line in it (December 2026): the limit on context phrases
(`MAX_PHRASES` in `src/context.rs`) is raised from 32 to 256. The change is
applied by `tinyasr_yama` in `scripts/bogliqliklar.sh`.

The offline translator from the original project (NLLB-200, CC-BY-NC-4.0,
non-commercial only) was **removed** from Voxly together with its engine
(CTranslate2, SentencePiece).

## Windows port (`win/`)

The Windows port (`win/`, work in progress) has the same feature set minus the
translator, auto-updater and statistics. It still uses
[whisper.cpp](https://github.com/ggml-org/whisper.cpp) (MIT) with
[Whisper large-v3-turbo](https://github.com/openai/whisper) (MIT) and
[rubaiSTT v2 medium](https://huggingface.co/islomov/rubaistt_v2_medium) by
**islomov** (Apache-2.0). In addition it ships
LLVM libc++/libunwind/OpenMP (Apache-2.0 WITH LLVM-exception), the mingw-w64
runtime (ZPL-2.1) and is packaged with Inno Setup. Its full license file is
built with `scripts/litsenziyalar.sh <file> win`.

## Voxly itself

Voxly is licensed under the [GNU General Public License v3.0 or later](LICENSE),
because its speech engine is. Whoever receives the app may also get its complete
source code: <https://github.com/FarhodNomonov/voxly>.

Voxly is a fork of [Kotib](https://github.com/MuhammadMirrr/kotib) by
Muhammad Mirqobilov, released under the [MIT License](LICENSE.Kotib-MIT). That
copyright notice must stay in `LICENSE.Kotib-MIT` and in every copy of the app.
