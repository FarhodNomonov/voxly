// Nutqni tanish yadrosi — model yuklash, transkripsiya, RAM'ni boʻshatish.
//
// macOS'dagi `Nutq` sinfining ekvivalenti (`src/nutq.swift`): dvigatel
// (tinyasr) va u bilan ishlaydigan C shim (`src/nutq_bridge.c`) ikkala
// platformada bitta. Shim ip-xavfsiz emas, shuning uchun hamma chaqiruvni
// bitta ishchi oqim navbat bilan bajaradi.
#pragma once

#include "matn_format.h"   // Segment
#include "model_tanlov.h"  // NutqTili, model fayllari

#include <functional>
#include <string>
#include <vector>

namespace rubai {

struct TranscribeResult {
    std::wstring text;     // muvaffaqiyatda — tanilgan matn
    std::wstring error;    // xato boʻlsa — foydalanuvchiga xabar
    double seconds = 0.0;  // qancha vaqt ketdi
    bool ok() const { return error.empty(); }
};

class Engine {
public:
    static Engine& instance();

    // Shu til modelining yoʻli: `<exe papkasi>\models\<fayl>`. Model yoki
    // VAD fayli joyida boʻlmasa — boʻsh satr.
    static std::wstring findModel(NutqTili til);

    // Model fayllari yoʻqligi haqida xabar (banner, xato, ogohlantirish).
    static std::wstring modelYoqXabari();

    // Nutq tili va lugʻat (Sozlamalar). Faqat qiymatni saqlaydi: model ishchi
    // oqimda, navbatdagi ish oldidan almashadi — ketayotgan ish buzilmaydi.
    // Fayl ishi (`setBand(true)`) boshlangan tilda tugaydi.
    void setNutqTili(NutqTili til);
    NutqTili nutqTili() const;
    // Ism va atamalar, vergul bilan.
    void setLugat(const std::wstring& lugat);

    void setIdleUnloadSeconds(int seconds);

    // Modelni fonda oldindan yuklaydi (~0,3 s) — ilova ochilganda va yozish
    // boshlanganda chaqiriladi: foydalanuvchi gapirib boʻlguncha tayyor turadi.
    // Bloklamaydi.
    void preload();

    // Transkripsiyani navbatga qoʻyadi. `done` ISHCHI OQIMDA chaqiriladi —
    // UI'ga tegishli ish qiluvchi chaqiruvchi uni asosiy oqimga oʻtkazishi kerak.
    void transcribeAsync(std::vector<float> samples, std::function<void(TranscribeResult)> done);

    // Sinxron variant (CLI va testlar uchun).
    TranscribeResult transcribe(const std::vector<float>& samples);

    // Studiya yoʻli: gaplar va ularning vaqti bilan. BLOKLAYDI, lekin ish
    // diktovka bilan bitta navbatda bajariladi. `jarayon` (0…100) va `bekor`
    // ishchi oqimda chaqiriladi, ikkalasi ham boʻsh boʻlishi mumkin.
    //
    // 0 — muvaffaqiyat, 1 — xato (`xato` toʻldiriladi), 2 — bekor qilindi.
    int transcribeSegments(const std::vector<float>& samples,
                           const std::function<void(int)>& jarayon,
                           const std::function<bool()>& bekor, std::vector<Segment>& chiqish,
                           std::wstring& xato);

    // Uzoq ish (fayl transkripsiyasi) davomida modelni RAM'da ushlaydi va
    // tilni qotiradi: boʻlaklar ORASIDA dekodlash ketadi, navbat boʻsh turadi —
    // idle taymer modelni boʻshatib yubormasin, Sozlamalarda almashtirilgan
    // til esa matnning ikkinchi yarmiga tushib qolmasin.
    //
    // Chaqiruvchi buni ISHONCHLI tarzda `false` ga qaytarishi shart.
    void setBand(bool band);

    // Ishchi oqimni toʻxtatadi. Ilova yopilishida chaqiriladi.
    void shutdown();

private:
    Engine();
    ~Engine();
    Engine(const Engine&) = delete;
    Engine& operator=(const Engine&) = delete;

    struct Impl;
    Impl* d;
};

}  // namespace rubai
