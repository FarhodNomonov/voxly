// Nutqni tanish yadrosi: model yuklash, diktovka va Studiya transkripsiyasi,
// RAM'dan boʻshatish. tinyasr ustidagi C shim — `nutq_bridge.c`.
// Hamma chaqiruv bitta serial navbatda (`q`).

import Foundation

final class Nutq {
    static let shared = Nutq()

    /// Xotiradagi model fayli (nil — yuklanmagan). Rus va ingliz bitta faylda.
    private var yuklangan: String?
    private let q = DispatchQueue(label: "voxly.nutq", qos: .userInitiated)

    /// Hisoblash oqimlari. Oʻlchov (i7-9750H, 6 ta 6–7 s lik jumla): 1 oqim —
    /// 1,47 s, 2 — 1,31, 3 — 0,96, 4 — 0,97, 6 — 0,98: uchtadan keyin foyda yoʻq.
    /// Apple Silicon'da tejamkor yadrolar aralashsa sekinlashadi — faqat tezkorlari.
    static let oqimlar: Int32 = {
        func soni(_ kalit: String) -> Int32? {
            var n: Int32 = 0
            var len = MemoryLayout<Int32>.size
            return sysctlbyname(kalit, &n, &len, nil, 0) == 0 && n > 0 ? n : nil
        }
        return min(4, soni("hw.perflevel0.physicalcpu") ?? soni("hw.physicalcpu") ?? 2)
    }()

    /// Joriy til modelini yuklaydi (`q` navbatida, ~0,3 s). Muvaffaqiyatda nil,
    /// aks holda foydalanuvchiga koʻrsatiladigan xato.
    private func tayyorla() -> String? {
        let til = Prefs.nutqTili
        nutq_sozla(til.kod, Prefs.lugat)
        if yuklangan == til.modelFayli { return nil }
        guard let papka = Bundle.main.resourceURL else { return tr("Файл модели не найден", "Model file not found") }
        yuklangan = nil
        let rc = nutq_yukla(
            papka.appendingPathComponent(til.modelFayli).path, papka.appendingPathComponent(vadFayli).path,
            Nutq.oqimlar)
        guard rc == 0 else {
            RubaiLog.write("XATO: \(til.modelFayli) yuklanmadi: \(String(cString: nutq_xato()))")
            return tr("Не удалось загрузить модель — переустановите Voxly", "Couldn't load the model — reinstall Voxly")
        }
        RubaiLog.write("model yuklandi: \(til.modelFayli), til: \(til.kod)")
        yuklangan = til.modelFayli
        return nil
    }

    /// Modelni oldindan yuklaydi — yozish boshlanganda chaqiriladi, foydalanuvchi
    /// gapirib boʻlguncha tayyor turadi. Xato boʻlsa `transcribe` qaytaradi.
    func isit() { q.async { _ = self.tayyorla() } }

    func transcribe(
        _ samples: [Float], done: @escaping (String) -> Void,
        fail: @escaping (String) -> Void = { _ in }
    ) {
        q.async {
            if let xato = self.tayyorla() {
                DispatchQueue.main.async { fail(xato) }; return
            }
            let c = samples.withUnsafeBufferPointer { nutq_matn($0.baseAddress, Int32($0.count)) }
            // NULL — xato, boʻsh satr — «ovoz yoʻq»: ikkalasi har xil xabar (A3).
            guard let c else {
                RubaiLog.write("XATO: nutq_matn: \(String(cString: nutq_xato()))")
                DispatchQueue.main.async { fail(tr("Не удалось распознать", "Transcription failed")) }
                return
            }
            let matn = String(cString: c)
            nutq_satr_boshat(c)
            DispatchQueue.main.async { done(matn) }
        }
    }

    /// Gaplar bilan transkripsiya. `progress` 0…100, asosiy oqimda chaqiriladi.
    /// `bekor` esa `q` navbati oqimidan chaqiriladi — asosiy oqimda EMAS: u
    /// thread-safe, side-effect'siz va TEZ boʻlishi SHART. true qaytarsa ish
    /// toʻxtaydi va `fail("bekor")` chaqiriladi.
    /// DIQQAT: `q` — serial navbat, shuning uchun diktovka bilan avtomatik qulflangan.
    func transcribeSegments(
        _ samples: [Float],
        progress: @escaping (Int) -> Void,
        bekor: @escaping () -> Bool,
        done: @escaping ([Segment]) -> Void,
        fail: @escaping (String) -> Void
    ) {
        q.async {
            if let xato = self.tayyorla() {
                DispatchQueue.main.async { fail(xato) }; return
            }

            // C callback'lar Swift closure'ni ushlay olmaydi — ularni box orqali
            // uzatamiz. Box `withExtendedLifetime` davomida tirik turadi.
            final class Box {
                var segs: [Segment] = []
                let progress: (Int) -> Void
                let bekor: () -> Bool
                init(_ p: @escaping (Int) -> Void, _ b: @escaping () -> Bool) {
                    progress = p; bekor = b
                }
                static func dan(_ ud: UnsafeMutableRawPointer) -> Box {
                    Unmanaged<Box>.fromOpaque(ud).takeUnretainedValue()
                }
            }
            let box = Box({ p in DispatchQueue.main.async { progress(p) } }, bekor)

            let rc = withExtendedLifetime(box) {
                samples.withUnsafeBufferPointer { buf in
                    nutq_gaplar(
                        buf.baseAddress, Int32(buf.count),
                        { matn, boshi, oxiri, ud in
                            guard let matn, let ud else { return }
                            Box.dan(ud).segs.append(Segment(t0: boshi, t1: oxiri, matn: String(cString: matn)))
                        },
                        { foiz, ud in
                            guard let ud else { return }
                            Box.dan(ud).progress(Int(foiz))
                        },
                        { ud in
                            guard let ud else { return false }
                            return Box.dan(ud).bekor()
                        },
                        Unmanaged.passUnretained(box).toOpaque())
                }
            }

            if rc == 2 { DispatchQueue.main.async { fail("bekor") }; return }
            guard rc == 0 else {
                RubaiLog.write("XATO: nutq_gaplar: \(String(cString: nutq_xato()))")
                DispatchQueue.main.async { fail(tr("Ошибка распознавания", "Transcription error")) }
                return
            }
            DispatchQueue.main.async { done(box.segs) }
        }
    }

    func unload() { q.async { if self.yuklangan != nil { nutq_boshat(); self.yuklangan = nil } } }

    /// Studiya ishi (`TranskripsiyaIshi`) ketayotganini bildiradi — idle-unload
    /// taymeri modelni RAM'dan boʻshatib yubormasligi uchun.
    ///
    /// EGALIK SHARTNOMASI: `transcribeSegments` bu bayroqni OʻZI oʻrnatmaydi/tozalamaydi
    /// (chunki `q` navbati chaqiruvlar orasida — masalan, koʻp soatlik faylni
    /// boʻlaklarga boʻlib audio dekodlash bosqichida — boʻsh turishi mumkin, va aynan
    /// oʻsha oraliqda idle-taymer oʻtib ketishi mumkin). Bayroqni ish SOHIBI —
    /// `TranskripsiyaIshi` — boshqaradi:
    /// ish boshlanishidan oldin `true`, ish tugagach — muvaffaqiyat, xato yoki bekor
    /// qilishdan qatʼiy nazar, HAR BIR chiqish yoʻlida — `false` qilib qoʻyishi shart.
    private var bandLock = NSLock()
    private var _band = false
    var band: Bool {
        get { bandLock.lock(); defer { bandLock.unlock() }; return _band }
        set { bandLock.lock(); _band = newValue; bandLock.unlock() }
    }
}
