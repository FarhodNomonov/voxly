// Nutq modellari — qaysi til qaysi faylni ishlatadi (sof mantiq). macOS'dagi
// `src/model_tanlov.swift` ning ekvivalenti: fayl nomlari va til kodlari AYNAN
// bir xil (`win/tests/mac/parametr-tekshir.sh` solishtiradi).
//
// Modellar ilova bilan birga keladi (`<exe papkasi>\models\`), hech narsa
// yuklab olinmaydi. Rus va ingliz — bitta fayl, faqat til kodi almashadi.
#pragma once

#include "config.h"  // NutqTili
#include "ui_tili.h"

namespace rubai {

inline constexpr wchar_t kModelPapka[] = L"models";
inline constexpr wchar_t kVadFayli[] = L"silero_vad.onnx";

inline const wchar_t* modelFayli(NutqTili til) {
    return til == NutqTili::Ozbek ? L"uz.tzf" : L"en-ru-uk.tzf";
}

// Modeldagi til kodi (`nutq_sozla`). Oʻzbekcha — rus aralash nutqni ham
// tushunadigan variant.
inline const char* modelTilKodi(NutqTili til) {
    switch (til) {
        case NutqTili::Rus: return "ru";
        case NutqTili::Ingliz: return "en";
        case NutqTili::Ozbek: return "uz-Latin-Russian";
    }
    return "ru";
}

// Natija boʻsh chiqqanda koʻrsatiladi. Dvigatel boshqa tildagi nutqqa aynan
// BOʻSH matn qaytaradi — «говорите громче» deyish odamni adashtirardi.
inline std::wstring tanilmadi(NutqTili til) {
    switch (til) {
        case NutqTili::Rus:
            return tr(L"Речь не распознана. Язык речи сейчас: русский",
                      L"No speech recognized. Speech language: Russian");
        case NutqTili::Ingliz:
            return tr(L"Речь не распознана. Язык речи сейчас: английский",
                      L"No speech recognized. Speech language: English");
        case NutqTili::Ozbek:
            return tr(L"Речь не распознана. Язык речи сейчас: узбекский",
                      L"No speech recognized. Speech language: Uzbek");
    }
    return {};
}

}  // namespace rubai
