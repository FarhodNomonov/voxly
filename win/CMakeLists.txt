cmake_minimum_required(VERSION 3.21)
project(Voxly LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)

# Build yo'li — macOS'da llvm-mingw bilan: win/build-mac.sh (cross-compile).
# MSVC bo'laklari eski win/build.ps1 dan qolgan, 1.3 da sinalmagan.
if(MSVC)
    # /utf-8 — manba fayllar UTF-8 da (o'zbekcha izohlar va UI matnlari).
    # Busiz MSVC ularni tizim kod sahifasida o'qib buzadi.
    add_compile_options(/utf-8 /W4 /permissive-)
else()
    add_compile_options(-Wall -Wextra -finput-charset=UTF-8 -fexec-charset=UTF-8)
    # -municode: WinMain o'rniga wWinMain (UTF-16 argv) kirish nuqtasi bo'lsin.
    # -static: libc++/libunwind DLL'lari kerak bo'lmasin — bitta mustaqil .exe.
    add_link_options(-municode -static)
endif()
# Eng past qo'llab-quvvatlanadigan tizim — Windows 10 1809 (build 17763), win/README.md
# dagi talab bilan bir xil. mingw sarlavhalari yangi API'larni (masalan
# SetProcessDpiAwarenessContext) aynan shu bayroqlar ostida ochadi; MSVC ularni
# o'zi qo'yadi, shuning uchun u yerda bu faqat aniqlik kiritadi.
add_compile_definitions(UNICODE _UNICODE NOMINMAX WIN32_LEAN_AND_MEAN
                        WINVER=0x0A00 _WIN32_WINNT=0x0A00 NTDDI_VERSION=0x0A000006)

# -------------------------------------------------------------------- versiya
#
# Yagona manba — repo ildizidagi `VERSION` (macOS build.sh va make_pkg.sh ham
# shundan oladi). Undan `kotib_versiya.h` yaratiladi va app.rc uni ishlatadi.
# CMAKE_CONFIGURE_DEPENDS: VERSION oʻzgarsa build oʻzi qayta konfiguratsiya
# qilinadi — eski raqam .exe ichida qolib ketmaydi.
set(KOTIB_VERSION_FILE "${CMAKE_CURRENT_SOURCE_DIR}/../VERSION")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${KOTIB_VERSION_FILE}")
file(STRINGS "${KOTIB_VERSION_FILE}" KOTIB_VERSIYA LIMIT_COUNT 1)
string(STRIP "${KOTIB_VERSIYA}" KOTIB_VERSIYA)
if(NOT KOTIB_VERSIYA MATCHES "^([0-9]+)\\.([0-9]+)\\.([0-9]+)(-[0-9A-Za-z.]+)?$")
    message(FATAL_ERROR "VERSION notoʻgʻri: '${KOTIB_VERSIYA}' (kutilgan: 1.2.0 yoki 1.2.0-sinov1)")
endif()
set(KOTIB_VER_KATTA    "${CMAKE_MATCH_1}")
set(KOTIB_VER_KICHIK   "${CMAKE_MATCH_2}")
set(KOTIB_VER_TUZATISH "${CMAKE_MATCH_3}")
# Windows versiya resursida har raqam 16 bitlik.
foreach(_qism KOTIB_VER_KATTA KOTIB_VER_KICHIK KOTIB_VER_TUZATISH)
    if(${_qism} GREATER 65535)
        message(FATAL_ERROR "VERSION: ${${_qism}} > 65535 — Windows versiya resursiga sigʻmaydi")
    endif()
endforeach()
configure_file(res/kotib_versiya.h.in "${CMAKE_CURRENT_BINARY_DIR}/gen/kotib_versiya.h" @ONLY)
message(STATUS "Voxly versiyasi: ${KOTIB_VERSIYA}")
# Bogʻliqlik QOʻLDA koʻrsatiladi: llvm-windres `.rc` uchun depfile yozmaydi
# (CMake uni kutadi, lekin fayl hech qachon paydo boʻlmaydi), shuning uchun
# Ninja app.rc ning `#include` va manifestini bilmaydi. Sinovda tutildi:
# VERSION oʻzgardi, sarlavha yangilandi, .exe esa eski versiya bilan qoldi.
set_source_files_properties(res/app.rc PROPERTIES OBJECT_DEPENDS
    "${CMAKE_CURRENT_BINARY_DIR}/gen/kotib_versiya.h;${CMAKE_CURRENT_SOURCE_DIR}/res/app.manifest")

# -------------------------------------------------------------------- tinyasr
#
# Nutq dvigateli — Rust'da yozilgan statik kutubxona. Uni `win/build-mac.sh`
# (scripts/bogliqliklar.sh → `tinyasr_yig`) yigʻadi va yoʻllarini beradi.
set(TINYASR_INCLUDE "" CACHE PATH "tinyasr/include papkasi")
set(TINYASR_LIB "" CACHE FILEPATH "libtinyasr.a")
if(NOT EXISTS "${TINYASR_INCLUDE}/tinyasr.h" OR NOT EXISTS "${TINYASR_LIB}")
    message(FATAL_ERROR "TINYASR_INCLUDE va TINYASR_LIB kerak — ./win/build-mac.sh ularni oʻzi beradi")
endif()

# --------------------------------------------------------------------- core

# Dvigatel ustidagi C shim va matn qoidalari — macOS bilan UMUMIY fayllar
# (`src/`): ikki platforma bir xil matn berishi shart.
set(UMUMIY_SRC "${CMAKE_CURRENT_SOURCE_DIR}/../src")

add_library(rubai_core STATIC
    "${UMUMIY_SRC}/nutq_bridge.c"
    "${UMUMIY_SRC}/nutq_matn.c"
    core/util.cpp
    core/samples.cpp
    core/config.cpp
    core/engine.cpp
    core/wav.cpp
    core/audio_capture.cpp
    core/versiya.cpp
    core/matn_format.cpp
    core/media_decode.cpp
    core/json.cpp
    core/hujjat.cpp
    core/ish.cpp
    core/tarix.cpp
    core/saqlanmagan.cpp
    core/llm.cpp
    core/llm_sof.cpp
    core/amallar.cpp
    core/vaqt_format.cpp
    core/ui_tili.cpp
)

target_include_directories(rubai_core PUBLIC
    core
    # nutq_bridge.h, nutq_matn.h (umumiy)
    "${UMUMIY_SRC}"
    # kotib_versiya.h — toʻliq versiya satri
    "${CMAKE_CURRENT_BINARY_DIR}/gen"
    "${TINYASR_INCLUDE}"
)

target_link_libraries(rubai_core PUBLIC
    "${TINYASR_LIB}"
    # Rust standart kutubxonasi uchun (`rustc --print native-static-libs`).
    kernel32 ntdll userenv ws2_32 dbghelp synchronization
    shell32     # SHGetKnownFolderPath
    ole32       # COM (WASAPI)
    propsys     # PKEY_* qurilma xossalari
    winhttp     # LLM soʻrovlari
    credui      # API kalit — Credential Manager
    advapi32
    mfplat      # Media Foundation — audio/video dekodlash
    mfreadwrite
    mfuuid
    propsys
)

# KSDATAFORMAT_SUBTYPE_IEEE_FLOAT GUID'i. MSVC uni o'zining uuid.lib'idan oladi,
# mingw'da esa u alohida ksuser kutubxonasida yotadi.
if(NOT MSVC)
    target_link_libraries(rubai_core PUBLIC ksuser)
endif()

# ------------------------------------------------------------------- vosita

add_executable(rubai-cli tools/rubai_cli.cpp)
target_link_libraries(rubai-cli PRIVATE rubai_core)

# ------------------------------------------------------------------- testlar
#
# macOS'dagi `src/test.sh` ning ekvivalenti. Sof mantiq (matn formatlash,
# JSON, sozlamalar) ikkala platformada BIR XIL natija berishi shart —
# buni faqat test ushlab turadi.
#
# Windows binarisi, shuning uchun macOS'da ishlamaydi: uni VM'da yoki
# Windows mashinada ishga tushiring.

add_executable(voxly-testlar
    tests/main.cpp
    tests/test_matn_format.cpp
    tests/test_json.cpp
    tests/test_llm.cpp
    tests/test_vaqt_format.cpp
    tests/test_saqlanmagan.cpp
    tests/test_sozlama.cpp
    tests/test_nutq.cpp
)
target_link_libraries(voxly-testlar PRIVATE rubai_core)

# ------------------------------------------------------------------ UI qatlami
#
# Native Direct2D interfeysi. Yadrodan (rubai_core) alohida turadi, chunki
# `rubai-cli` va testlar UI'siz ishlaydi va Direct2D'ni ulash ularga ortiqcha.

add_library(rubai_ui STATIC
    ui/uslub.cpp
    ui/vidjet.cpp
    ui/asosiy_oyna.cpp
    ui/yozish_tab.cpp
    ui/fayl_tab.cpp
    ui/matn_maydon.cpp
    ui/soragich.cpp
)
target_include_directories(rubai_ui PUBLIC ui)
# comctl32 — `SetWindowSubclass` (matn maydoni), comdlg32 — fayl dialoglari.
target_link_libraries(rubai_ui PUBLIC rubai_core d2d1 dwrite comctl32 comdlg32)

# UI'ni yadrosiz sinash uchun kichik dastur (relizga kirmaydi).
add_executable(ui-demo WIN32 tools/ui_demo.cpp res/app.rc)
target_link_libraries(ui-demo PRIVATE rubai_ui)
target_include_directories(ui-demo PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/gen")
if(MSVC)
    set_target_properties(ui-demo PROPERTIES LINK_FLAGS "/MANIFEST:NO")
endif()

# ------------------------------------------------------------------- ilova

add_executable(Voxly WIN32
    ui/app.cpp
    ui/app_diktovka.cpp
    ui/autostart.cpp
    ui/inserter.cpp
    ui/overlay.cpp
    ui/settings_window.cpp
    ui/settings_window_llm.cpp
    res/app.rc
)
target_link_libraries(Voxly PRIVATE rubai_ui comctl32 dwmapi)
# app.rc → kotib_versiya.h (yuqoridagi «versiya» boʻlimi).
target_include_directories(Voxly PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/gen")

# Manifest res/app.rc orqali joylanadi. Linker'ning o'z manifestini
# o'chiramiz, aks holda ikkita RT_MANIFEST resursi to'qnashadi (CVT1100).
# mingw linkeri o'zi manifest qo'shmaydi, unda bu kerak emas.
if(MSVC)
    set_target_properties(Voxly PROPERTIES LINK_FLAGS "/MANIFEST:NO")
endif()
