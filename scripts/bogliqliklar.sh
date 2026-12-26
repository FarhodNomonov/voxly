# shellcheck shell=bash
# Pinlangan bogʻliqliklarni (`scripts/bogliqliklar.env`) oʻqiydi va ularni
# klonlash/tekshirish yordamchisini beradi. Ishga tushirilmaydi — `source`
# qilinadi (setup.sh, win/build-mac.sh):
#
#   source "$ROOT/scripts/bogliqliklar.sh"
#   bogliqlik_tayyorla "$ROOT/whisper.cpp" "$WHISPER_URL" "$WHISPER_COMMIT"

# shellcheck source=bogliqliklar.env
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bogliqliklar.env"

# bogliqlik_tayyorla <papka> <url> <commit> [--submodullar]
#
# Papka yoʻq boʻlsa — aynan shu commit'ni klonlaydi (faqat bitta commit,
# tarixsiz). Bor boʻlsa — HEAD pin bilan bir xilligini tekshiradi va mos
# kelmasa TOʻXTAYDI: boshqa commit'dan yigʻilgan kutubxona ikki platformada
# boshqacha natija beradi, buni jim oʻtkazib yuborib boʻlmaydi. Mahalliy
# nusxani skript oʻzi almashtirmaydi — unda tajriba oʻzgarishlari boʻlishi
# mumkin, build papkalarini qayta yigʻish esa 25 daqiqagacha oladi.
bogliqlik_tayyorla() {
    local papka="$1" url="$2" commit="$3" sub="${4:-}"
    local nom
    nom="$(basename "$papka")"

    if [ -e "$papka" ]; then
        # `.git` boʻlmasa `git -C` yuqoriga chiqib Kotib repo'sining oʻzini
        # topardi va chalkash xato berardi.
        if [ ! -e "$papka/.git" ]; then
            echo "Xato: $papka git nusxasi emas — oʻchirib, skriptni qayta ishga tushiring." >&2
            return 1
        fi
        local hozir
        hozir="$(git -C "$papka" rev-parse HEAD)"
        if [ "$hozir" != "$commit" ]; then
            local sub_buyruq=""
            [ "$sub" = --submodullar ] && sub_buyruq="
  git -C \"$papka\" submodule update --init --recursive"
            cat >&2 <<XATO
Xato: $nom pinlangan commit'da emas.
  hozir: $hozir
  pin:   $commit   (scripts/bogliqliklar.env)

Pinga oʻtish:
  git -C "$papka" fetch --depth 1 origin $commit
  git -C "$papka" checkout --detach $commit$sub_buyruq
Soʻng $nom ning build papkalarini oʻchirib, skriptni qayta ishga tushiring.
XATO
            return 1
        fi
        return 0
    fi

    echo "==> $nom klonlanmoqda (${commit:0:12})"
    # Vaqtinchalik papkaga: tarmoq uzilsa yarim klon asosiy nom bilan
    # qolmasin — aks holda keyingi ishga tushirish uni «tayyor» deb oʻylaydi.
    local vaqtinchalik="$papka.yuklanmoqda"
    rm -rf "$vaqtinchalik"
    git init -q "$vaqtinchalik"
    git -C "$vaqtinchalik" remote add origin "$url"
    # GitHub istalgan commit'ni SHA boʻyicha berishga ruxsat beradi, shuning
    # uchun teg yoki branch kerak emas va `--depth 1` yetadi.
    git -C "$vaqtinchalik" fetch -q --depth 1 origin "$commit"
    git -C "$vaqtinchalik" checkout -q --detach FETCH_HEAD
    if [ "$sub" = --submodullar ]; then
        # Faqat CPU build'ga keraklilari. cutlass/thrust — CUDA uchun (yuzlab MB,
        # sekin tarmoqda klon uzilib qolardi), googletest — testlar uchun.
        git -C "$vaqtinchalik" submodule update -q --init --recursive --depth 1 -- \
            third_party/cpu_features third_party/spdlog third_party/ruy third_party/cxxopts
    fi
    mv "$vaqtinchalik" "$papka"
}

# sparkle_tayyorla <papka>
#
# Sparkle relizini (`SPARKLE_URL`) yuklab, sha256 ni tekshirib, <papka> ga
# ochadi. Allaqachon shu versiya ochilgan boʻlsa — hech narsa qilmaydi.
# Papka gitignore'da: framework va vositalar repoga tushmaydi.
sparkle_tayyorla() {
    local papka="$1"
    if [ -f "$papka/.versiya" ] && [ "$(cat "$papka/.versiya")" = "$SPARKLE_VERSIYA" ]; then
        return 0
    fi
    echo "==> Sparkle $SPARKLE_VERSIYA yuklanmoqda"
    local arxiv="$papka.tar.xz.yuklanmoqda"
    curl -fL --progress-bar -o "$arxiv" "$SPARKLE_URL"
    local hash
    hash="$(shasum -a 256 "$arxiv" | cut -d' ' -f1)"
    if [ "$hash" != "$SPARKLE_SHA256" ]; then
        echo "Xato: Sparkle arxivining sha256 mos emas (olingan: $hash)" >&2
        rm -f "$arxiv"
        return 1
    fi
    rm -rf "$papka"
    mkdir -p "$papka"
    tar -xJf "$arxiv" -C "$papka"
    rm -f "$arxiv"
    echo "$SPARKLE_VERSIYA" > "$papka/.versiya"
}

# vad_tayyorla <fayl> — Silero VAD modeli (S12) `<fayl>` da: yoʻq yoki sha256
# mos kelmasa pinlangan manbadan yuklab olinadi va tekshiriladi.
vad_tayyorla() {
    local fayl="$1" hash
    if [ -f "$fayl" ]; then
        hash="$(shasum -a 256 "$fayl" | cut -d' ' -f1)"
        [ "$hash" = "$VAD_SHA256" ] && return 0
    fi
    echo "==> VAD modeli ($VAD_NOM) yuklanmoqda"
    mkdir -p "$(dirname "$fayl")"
    curl -fL --progress-bar -o "$fayl.yuklanmoqda" "$VAD_URL"
    hash="$(shasum -a 256 "$fayl.yuklanmoqda" | cut -d' ' -f1)"
    if [ "$hash" != "$VAD_SHA256" ]; then
        echo "Xato: VAD modelining sha256 mos emas (olingan: $hash)" >&2
        rm -f "$fayl.yuklanmoqda"
        return 1
    fi
    mv "$fayl.yuklanmoqda" "$fayl"
}

# tinyasr_tayyorla <papka> — dvigatel manbasi (src, include, LICENSE) pinlangan
# commit'dan. Oddiy klon EMAS: repoda 40 ta til modeli bor (~1,2 GB), shuning
# uchun `blob:none` + sparse — faqat kerakli fayllar (~1 MB) keladi.
# DIQQAT: shu nusxada `git ls-tree -l` yoki `git log -p` ishlatmang — ular
# yetishmagan hamma modelni yuklab oladi.
tinyasr_tayyorla() {
    local papka="$1" v="$1.yuklanmoqda"
    if [ -d "$papka/.git" ]; then
        [ "$(git -C "$papka" rev-parse HEAD)" = "$TINYASR_COMMIT" ] && { tinyasr_yama "$papka"; return; }
        echo "Xato: $papka pinlangan commit'da emas ($TINYASR_COMMIT) — papkani oʻchirib, qayta ishga tushiring." >&2
        return 1
    fi
    echo "==> tinyasr (${TINYASR_COMMIT:0:12}) yuklanmoqda"
    rm -rf "$v"
    git init -q "$v"
    git -C "$v" remote add origin "$TINYASR_URL"
    git -C "$v" sparse-checkout set --no-cone /src/ /include/ /Cargo.toml /README.md /LICENSE
    git -C "$v" fetch -q --depth 1 --filter=blob:none origin "$TINYASR_COMMIT"
    git -C "$v" checkout -q --detach FETCH_HEAD
    tinyasr_yama "$v"
    mv "$v" "$papka"
}

# Dvigatelga yagona oʻzgartirishimiz: lugʻat iboralari chegarasi 32 → 256.
# 32 ta — kelishik shakllari bilan atigi 7–8 ism; 34 ta ismda shakllar sigʻmay,
# «Улугбека» oʻrniga «Улугбек» chiqardi. 256 da hammasi joyida, oddiy gaplar
# (10 ta) oʻzgarmadi (26.12.2026). Yangi pinda bu qator topilmasa — toʻxtaydi.
tinyasr_yama() {
    local f="$1/src/context.rs"
    grep -q '^const MAX_PHRASES: usize = 256;$' "$f" && return 0
    grep -q '^const MAX_PHRASES: usize = 32;$' "$f" || {
        echo "Xato: tinyasr/src/context.rs da MAX_PHRASES topilmadi — yamani yangi versiyaga moslang." >&2
        return 1
    }
    sed -i '' 's/^const MAX_PHRASES: usize = 32;$/const MAX_PHRASES: usize = 256;/' "$f"
}

# tinyasr_model <chiqish-fayli> <repodagi-nom> <gz-sha256> — modelni yuklab,
# tekshirib, ochadi. Tayyor fayl yonida `.sha256` — qaysi pindan olingani.
tinyasr_model() {
    local fayl="$1" nom="$2" kerak="$3" hash
    [ -f "$fayl" ] && [ "$(cat "$fayl.sha256" 2>/dev/null)" = "$kerak" ] && return 0
    echo "==> $nom yuklanmoqda"
    mkdir -p "$(dirname "$fayl")"
    curl -fL --progress-bar -o "$fayl.gz" "$TINYASR_RAW/$TINYASR_COMMIT/models/$nom.gz"
    hash="$(shasum -a 256 "$fayl.gz" | cut -d' ' -f1)"
    if [ "$hash" != "$kerak" ]; then
        echo "Xato: $nom sha256 mos emas (kutilgan $kerak, olingan $hash)" >&2
        rm -f "$fayl.gz"
        return 1
    fi
    gunzip -f "$fayl.gz"
    echo "$kerak" > "$fayl.sha256"
}

# Hamma modellar <papka> ga: rus/ingliz, oʻzbek, VAD.
tinyasr_modellari() {
    tinyasr_model "$1/en-ru-uk.tzf" en-ru-uk.tzf "$TINYASR_RU_SHA256"
    tinyasr_model "$1/uz.tzf" uz.tzf "$TINYASR_UZ_SHA256"
    tinyasr_model "$1/silero_vad.onnx" silero_vad.onnx "$TINYASR_VAD_SHA256"
}

# tinyasr_yig <manba-papkasi> <rust-triple> — statik kutubxona (libtinyasr.a).
# Yoʻli stdout'ga chiqadi, jarayon xabarlari stderr'ga.
tinyasr_yig() {
    local papka="$1" triple="$2" cargo
    cargo="$(command -v cargo || echo "$HOME/.cargo/bin/cargo")"
    [ -x "$cargo" ] || { echo "Xato: Rust yoʻq. Oʻrnatish: https://rustup.rs" >&2; return 1; }
    (cd "$papka" && MACOSX_DEPLOYMENT_TARGET=13.0 PATH="$(dirname "$cargo"):$PATH" \
        nice -n 10 "$cargo" build -q --release --features c-api --target "$triple" -j4 >&2)
    echo "$papka/target/$triple/release/libtinyasr.a"
}
