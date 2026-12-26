// `nutq_matn.c` testlari — dvigatel JSON'i, oʻzbek imlosi, uch nuqta, lugʻat.

import Foundation

private func satr(_ c: UnsafeMutablePointer<CChar>?) -> String {
    guard let c else { return "<NULL>" }
    defer { free(c) }
    return String(cString: c)
}
private func nuqta(_ s: String) -> String {
    let c = strdup(s)
    nutq_uch_nuqta(c)
    return satr(c)
}
private func harflar(_ s: String, _ l: String, _ q: Int32 = 1) -> String { satr(nutq_lugat_harflar(s, l, q)) }

func nutqMatnTestlari() {
    testQosh("nutq — dvigatel JSON'i") {
        var t0 = -1.0, t1 = -1.0
        var y: Int32 = -1
        tengmi(
            "soʻzlar va vaqt",
            satr(
                nutq_json_matn(
                    #"[{"text":"Привет,","start":0.52,"end":0.90},{"text":"как","start":1.00,"end":1.24}]"#, &t0, &t1,
                    &y)),
            "Привет, как")
        tengmi("boshi", t0, 0.52)
        tengmi("oxiri", t1, 1.24)
        tengmi("yopishmaydi", y, 0)
        tengmi(
            "join — boʻshliqsiz",
            satr(
                nutq_json_matn(
                    #"[{"text":"a","start":0.00,"end":1.00},{"text":"b","start":1.00,"end":2.00,"join":true}]"#, nil,
                    nil, nil)),
            "ab")
        tengmi(
            "ekranlangan belgilar",
            satr(nutq_json_matn(#"[{"text":"\"C:\\\u0009x\"","start":0.00,"end":1.00}]"#, nil, nil, nil)), #""C:\ x""#)
        // Matn ichida JSON kalitiga oʻxshash yozuv boʻlsa ham adashmaydi.
        tengmi(
            "matnda {\"text\":\"",
            satr(nutq_json_matn(#"[{"text":"{\"text\":\"z","start":0.00,"end":1.00}]"#, nil, nil, nil)), #"{"text":"z"#)
        tengmi("boʻsh roʻyxat", satr(nutq_json_matn("[]", nil, nil, nil)), "")
        tengmi("kesilgan JSON — qulamaydi", satr(nutq_json_matn(#"[{"text":"abc\"#, nil, nil, nil)), "abc")
        tengmi("NULL", satr(nutq_json_matn(nil, nil, nil, nil)), "<NULL>")
    }

    testQosh("nutq — oʻzbek imlosi") {
        tengmi(
            "kichik harflar", satr(nutq_uz_imlo("iş yaxşimi, zör, böliş, çiqdi, bağ")),
            "ish yaxshimi, zoʻr, boʻlish, chiqdi, bagʻ")
        tengmi("bosh harf", satr(nutq_uz_imlo("Şahar Çoy Özbek Ğisht")), "Shahar Choy Oʻzbek Gʻisht")
        tengmi("hammasi bosh harfda", satr(nutq_uz_imlo("ŞAHAR TOŞ")), "SHAHAR TOSH")
        tengmi("yolgʻiz bosh harf", satr(nutq_uz_imlo("Ş")), "Sh")
        tengmi("ruscha soʻz tegilmaydi", satr(nutq_uz_imlo("Так, qaragin, например")), "Так, qaragin, например")
        tengmi(
            "lugʻat uchun teskarisi", satr(nutq_uz_model("Shahzod, Oʻktam, Gʻulom, Chorsu, O'g'il")),
            "Şahzod, Öktam, Ğulom, Çorsu, Öğil")
        let namuna = "Shoshilmang, choʻpon togʻda"
        tengmi("borib-kelish", satr(nutq_uz_imlo(satr(nutq_uz_model(namuna)))), namuna)
    }

    testQosh("nutq — oxirgi uch nuqta") {
        tengmi("nuqtaga", nuqta("Да..."), "Да.")
        tengmi("bitta belgi", nuqta("Да…"), "Да.")
        tengmi("soʻroq qoladi", nuqta("Да?..."), "Да?")
        tengmi("vergul ketadi", nuqta("Ну,..."), "Ну.")
        tengmi("oʻrtadagisi qoladi", nuqta("Ну... да."), "Ну... да.")
        tengmi("oddiy gap", nuqta("Привет."), "Привет.")
        tengmi("boʻsh", nuqta(""), "")
        tengmi("faqat nuqtalar", nuqta("..."), "...")
    }

    testQosh("nutq — lugʻat dvigatel uchun") {
        tengmi(
            "iboralar ajraladi", satr(nutq_lugat_asosiy(" Улугбек, Claude Code ;\n Voxly,, ")),
            "Улугбек - Claude Code - Voxly")
        tengmi("boʻsh", satr(nutq_lugat_asosiy(" , ")), "")
        tengmi("undosh", satr(nutq_lugat_shakllar("Улугбек")), "Улугбека Улугбеку Улугбеком Улугбеке")
        tengmi("-а", satr(nutq_lugat_shakllar("Дилноза")), "Дилнозы Дилнозу Дилнозой Дилнозе")
        tengmi("-га", satr(nutq_lugat_shakllar("Ольга")), "Ольги Ольгу Ольгой Ольге")
        tengmi("-ша", satr(nutq_lugat_shakllar("Маша")), "Маши Машу Машей Маше")
        tengmi("-ш", satr(nutq_lugat_shakllar("Бектош")), "Бектоша Бектошу Бектошем Бектоше")
        tengmi("-я", satr(nutq_lugat_shakllar("Мария")), "Марии Марию Марией Марие")
        tengmi("-й", satr(nutq_lugat_shakllar("Сергей")), "Сергея Сергею Сергеем Сергее")
        tengmi(
            "turlanmaydi: lotin, -и, kichik harf, ibora",
            satr(nutq_lugat_shakllar("Voxly, Тбилиси, деплой, Клод Код, Ян")), "")
    }

    testQosh("nutq — lugʻat bosh harflari") {
        tengmi("kelishik qoʻshimchasi", harflar("дождаться улугбека.", "Улугбек"), "дождаться Улугбека.")
        tengmi("ibora", harflar("открой claude code и voxly", "Voxly, Claude Code"), "открой Claude Code и Voxly")
        tengmi("oʻzbekcha qoʻshimcha", harflar("ulugbekdan soʻra", "Ulugbek"), "Ulugbekdan soʻra")
        tengmi("soʻz oʻrtasida emas", harflar("неулугбек", "Улугбек"), "неулугбек")
        tengmi("qisqa soʻz — faqat aynan", harflar("код и кодекс", "Код"), "Код и кодекс")
        tengmi("uzun dum — boshqa soʻz", harflar("каролинингский", "Каролин"), "каролинингский")
        tengmi("ingliz — qoʻshimchasiz", harflar("codex codexes", "Codex", 0), "Codex codexes")
        tengmi("eng uzuni yutadi", harflar("claude code", "Claude, Claude Code"), "Claude Code")
        tengmi("kichik harfli yozuv matnni buzmaydi", harflar("Деплой готов", "деплой"), "Деплой готов")
        tengmi("lugʻatsiz", harflar("привет", ""), "привет")
        tengmi("Ё", harflar("пётр", "Пётр"), "Пётр")
    }
}
