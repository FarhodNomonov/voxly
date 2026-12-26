// Nutq tillari va ularning modellari (sof mantiq).
//
// Modellar ilova ICHIDA keladi (`Contents/Resources`, hammasi ~80 MB) — yuklab
// olish oynasi, CDN va foydalanuvchi papkasidagi nusxalar yoʻq. Whisper
// davrida bu 574 + 823 MB edi va birinchi diktovka internet kutardi.
// Fayllar, sha256 va dvigatel commit'i — `scripts/bogliqliklar.env`.
//
// Foundation'dan boshqa hech narsa import qilmaydi — test.sh sinaydi.

import Foundation

/// Diktovka va fayl transkripsiyasi tili. Dvigatel har chaqiruvda BITTA til
/// oladi va uni oʻzi taxmin qilmaydi.
enum NutqTili: String, CaseIterable {
    case rus = "ru"
    case ingliz = "en"
    case ozbek = "uz"

    /// tinyasr til kodi. Oʻzbekcha — aralash rejim: ruscha soʻzlar kirillda
    /// qoladi («Так, qaragin…»), oʻzbekchasi lotinda. Oddiy «uz-Latn» ruscha
    /// soʻzni lotinlashtirardi («Tak», «naprimer»).
    var kod: String { self == .ozbek ? "uz-Latin-Russian" : rawValue }

    /// Model fayli. Rus va ingliz — bitta fayl: til almashsa qayta yuklanmaydi.
    var modelFayli: String { self == .ozbek ? "uz.tzf" : "en-ru-uk.tzf" }

    var nomi: String {
        switch self {
        case .rus: return tr("Русский", "Russian")
        case .ingliz: return tr("Английский", "English")
        case .ozbek: return tr("Узбекский (латиница)", "Uzbek (Latin)")
        }
    }

    /// Natija boʻsh chiqqanda koʻrsatiladi. Dvigatel boshqa tildagi nutqqa
    /// aynan BOʻSH matn qaytaradi (oʻlchandi: inglizcha gap ruscha rejimda) —
    /// «говорите громче» deyish odamni adashtirardi.
    var tanilmadi: String {
        switch self {
        case .rus:
            return tr("Речь не распознана. Язык речи сейчас: русский", "No speech recognized. Speech language: Russian")
        case .ingliz:
            return tr(
                "Речь не распознана. Язык речи сейчас: английский", "No speech recognized. Speech language: English")
        case .ozbek:
            return tr("Речь не распознана. Язык речи сейчас: узбекский", "No speech recognized. Speech language: Uzbek")
        }
    }

    /// Yangi oʻrnatishdagi tanlov.
    static let standart: NutqTili = .rus
}

/// Silero VAD — hamma til uchun bitta.
let vadFayli = "silero_vad.onnx"
