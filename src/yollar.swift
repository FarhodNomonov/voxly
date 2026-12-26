// Voxly — ilova fayllari turadigan yoʻllar, bitta joyda.
//
// Ilova avval "Audio-Matnga" deb atalgan va maʼlumotlarini
// ~/Library/Application Support/Audio-Matnga/ da saqlagan. Nom "Kotib"ga
// oʻzgargach papka nomi ham oʻzgardi — lekin mavjud foydalanuvchilarning
// diktovka tarixi va Studiya hujjatlari yoʻqolmasligi kerak. Shuning uchun
// `qollab` ga birinchi murojaatda eski papka bir marta yangisiga koʻchiriladi.
//
// Nega bitta enum: ilgari yoʻl uchta faylda (diktovka_tarixi, hujjat,
// model_download) alohida-alohida yasalar edi. Nom oʻzgarganda uchtasidan
// birini unutish — maʼlumot yoʻqotish demak. Endi manba bitta.
//
// Foundation'dan boshqa hech narsa import qilmaydi — test.sh buni qamraydi.

import Foundation

enum Yollar {

    static let papkaNomi = "Voxly"
    /// Oldingi nomlar, yangisidan eskisiga: Voxly — Kotib fork'i, Kotib esa
    /// avval «Audio-Matnga» edi. Birinchi topilgani koʻchiriladi.
    static let eskiPapkaNomlari = ["Kotib", "Audio-Matnga"]
    static var eskiPapkaNomi: String { eskiPapkaNomlari[0] }

    /// ~/Library/Application Support
    private static func appSupport(_ fm: FileManager = .default) -> URL {
        fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    // `static let` Swift'da dangasa va ip-xavfsiz (bir marta bajariladi), shuning
    // uchun koʻchirish jarayon davomida aynan bir marta ishlaydi — kim birinchi
    // boʻlib yoʻl soʻrasa ham.
    private static let birMartaKochirildi: Bool = kochir(baza: appSupport())

    /// ~/Library/Application Support/Voxly — birinchi murojaatda eski papkani koʻchiradi.
    static var qollab: URL {
        _ = birMartaKochirildi
        return appSupport().appendingPathComponent(papkaNomi, isDirectory: true)
    }

    /// ~/Library/Application Support/Voxly/diktovka-tarixi.json
    static var diktovkaTarixi: URL { qollab.appendingPathComponent("diktovka-tarixi.json") }

    /// ~/Library/Application Support/Voxly/saqlanmagan/ — matnga oʻgirib
    /// boʻlmagan diktovka ovozi (`saqlanmagan.swift`).
    static var saqlanmagan: URL { qollab.appendingPathComponent("saqlanmagan", isDirectory: true) }

    /// ~/Library/Application Support/Voxly/hujjatlar
    static var hujjatlar: URL { qollab.appendingPathComponent("hujjatlar", isDirectory: true) }

    /// Olib tashlangan oflayn tarjimon modellari (NLLB, CC-BY-NC — tijoratda
    /// ishlatib boʻlmaydi). Kotib'dan koʻchirilgan foydalanuvchida 1,4–3,4 GB
    /// joy egallab yotmasin — oʻchiriladi. Oʻchirgan boʻlsa `true`.
    ///
    /// `baza` parametri sinov uchun: testlar vaqtinchalik papka beradi.
    @discardableResult
    static func eskiTarjimaModellariniOchir(baza: URL, fm: FileManager = .default) -> Bool {
        var ochdi = false
        for nom in ["tarjima-model", "tarjima-model-33b"] {
            let eski = baza.appendingPathComponent(nom, isDirectory: true)
            if fm.fileExists(atPath: eski.path), (try? fm.removeItem(at: eski)) != nil { ochdi = true }
        }
        return ochdi
    }

    /// ~/Library/Logs/Kotib.log — Console.app shu papkani oʻzi koʻrsatadi.
    /// Ilgari log ~/rubai-stt/dictation.log da edi; eski fayl koʻchirilmaydi
    /// (log — bir martalik maʼlumot), shunchaki ishlatilmay qoladi.
    static var log: URL {
        let papka = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs", isDirectory: true)
        try? FileManager.default.createDirectory(at: papka, withIntermediateDirectories: true)
        return papka.appendingPathComponent("Voxly.log")
    }

    /// Eski nomdagi papkani yangisiga koʻchiradi. Koʻchirgan boʻlsa `true`.
    ///
    /// Qoidalar — hech qanday holatda maʼlumot yoʻqolmaydi:
    ///   • yangi papka allaqachon bor  → tegilmaydi (ustiga yozish yoʻq)
    ///   • eski papka yoʻq             → tegilmaydi (boʻsh papka ham yaratilmaydi)
    ///   • koʻchirish xato bersa       → `false`, ilova baribir ishlaydi
    ///
    /// `baza` parametri sinov uchun: testlar vaqtinchalik papka beradi.
    @discardableResult
    static func kochir(baza: URL, fm: FileManager = .default) -> Bool {
        let yangi = baza.appendingPathComponent(papkaNomi, isDirectory: true)
        guard !fm.fileExists(atPath: yangi.path) else { return false }
        for nom in eskiPapkaNomlari {
            let eski = baza.appendingPathComponent(nom, isDirectory: true)
            guard fm.fileExists(atPath: eski.path) else { continue }
            do {
                try fm.moveItem(at: eski, to: yangi)
                eskiTarjimaModellariniOchir(baza: yangi, fm: fm)
                return true
            } catch {
                return false
            }
        }
        return false
    }
}
