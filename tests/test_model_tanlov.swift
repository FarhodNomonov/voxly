// `model_tanlov.swift` (til → model fayli) va `ui_tili.swift` testlari.

import Foundation

func modelTanlovTestlari() {
    testQosh("model — til kodi va fayli") {
        tengmi("til kodlari", NutqTili.allCases.map(\.kod), ["ru", "en", "uz-Latin-Russian"])
        tengmi("ingliz — rus bilan bir model", NutqTili.ingliz.modelFayli, NutqTili.rus.modelFayli)
        tengmi("oʻzbek — oʻz modeli", NutqTili.ozbek.modelFayli == NutqTili.rus.modelFayli, false)
        // Sozlamada saqlangan qiymat — eski versiyalardan qoladi, oʻzgarmasin.
        tengmi("saqlanadigan qiymatlar", NutqTili.allCases.map(\.rawValue), ["ru", "en", "uz"])
    }

    testQosh("model — build aynan shu fayllarni ilovaga qoʻyadi") {
        let ildiz = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        tengmi("boʻsh natija xabari tilni aytadi", Set(NutqTili.allCases.map(\.tanilmadi)).count, 3)
        func matn(_ y: String) -> String {
            (try? String(contentsOf: ildiz.appendingPathComponent(y), encoding: .utf8)) ?? ""
        }
        let build = matn("src/build.sh"), yuklovchi = matn("scripts/bogliqliklar.sh")
        for f in Set(NutqTili.allCases.map(\.modelFayli) + [vadFayli]) {
            tekshir("build.sh: \(f)", build.contains(f))
            tekshir("bogliqliklar.sh: \(f)", yuklovchi.contains("/\(f)\""))
        }
        for k in ["TINYASR_RU_SHA256", "TINYASR_UZ_SHA256", "TINYASR_VAD_SHA256"] {
            let q = matn("scripts/bogliqliklar.env").split(separator: "\n").first { $0.hasPrefix(k + "=") }
            tengmi("\(k) — 64 belgi", q.map { $0.count - k.count - 1 }, 64)
        }
    }
}

func uiTiliTestlari() {
    testQosh("interfeys tili — tizim tillaridan") {
        tengmi("rus", UITili.tizimdan(["ru-RU"]), .ru)
        tengmi("oʻzbek → rus", UITili.tizimdan(["uz-Latn-UZ", "en-US"]), .ru)
        tengmi("ingliz", UITili.tizimdan(["en-US", "ru-RU"]), .en)
        tengmi("nemis → ingliz", UITili.tizimdan(["de-DE"]), .en)
        tengmi("nemis, keyin rus → rus", UITili.tizimdan(["de-DE", "ru"]), .ru)
        tengmi("boʻsh → ingliz", UITili.tizimdan([]), .en)
    }
}
