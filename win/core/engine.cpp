// Nutqni tanish yadrosi — model yuklash, transkripsiya navbati, RAM'ni
// boʻshatish. Interfeys va izohlar — `engine.h`.

#include "engine.h"

#include <windows.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <deque>
#include <mutex>
#include <thread>

#include "nutq_bridge.h"
#include "ui_tili.h"
#include "util.h"

namespace rubai {

namespace {

using Soat = std::chrono::steady_clock;

int millisekund(Soat::time_point t0) {
    return static_cast<int>(
        std::chrono::duration_cast<std::chrono::milliseconds>(Soat::now() - t0).count());
}

// Tezkor fizik yadrolar soni: gibrid protsessorda (Intel P+E) tejamkorlari
// hisobga olinmaydi — ular aralashsa ish sekinlashadi. 0 — aniqlab boʻlmadi.
int tezkorYadrolar() {
    DWORD bayt = 0;
    GetLogicalProcessorInformationEx(RelationProcessorCore, nullptr, &bayt);
    if (bayt == 0) return 0;
    std::vector<unsigned char> b(bayt);
    auto yozuv = [&](DWORD i) {
        return reinterpret_cast<SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX*>(b.data() + i);
    };
    if (!GetLogicalProcessorInformationEx(RelationProcessorCore, yozuv(0), &bayt)) return 0;
    int n = 0;
    BYTE eng = 0;
    for (DWORD i = 0; i < bayt; i += yozuv(i)->Size) {
        const BYTE k = yozuv(i)->Processor.EfficiencyClass;
        if (k > eng) {
            eng = k;
            n = 0;
        }
        if (k == eng) n++;
    }
    return n;
}

// Hisoblash oqimlari — macOS'dagi `Nutq.oqimlar` bilan bir xil qoida:
// uchtadan keyin foyda deyarli yoʻq, toʻrttadan koʻpi ortiqcha.
int oqimlar() {
    static const int n = [] {
        const int y = tezkorYadrolar();
        return y > 0 ? std::min(4, y) : 2;
    }();
    return n;
}

std::wstring modelYoli(const wchar_t* fayl) {
    const std::wstring exe = exeDir();
    return exe.empty() ? std::wstring() : exe + L"\\" + kModelPapka + L"\\" + fayl;
}

// Bosh va oxirgi boʻshliqlarsiz.
std::wstring qirqilgan(const std::wstring& s) {
    const size_t a = s.find_first_not_of(L" \t\r\n");
    if (a == std::wstring::npos) return {};
    return s.substr(a, s.find_last_not_of(L" \t\r\n") - a + 1);
}

}  // namespace

// Qulflash qoidasi:
//   - `mu` sozlamalar (til, lugʻat, band), navbat, stopping, preloadQueued va
//     lastUse ni himoya qiladi;
//   - `yuklangan` va `nutq_*` ga FAQAT ishchi oqim tegadi.
struct Engine::Impl {
    struct Job {
        std::vector<float> samples;
        std::function<void(TranscribeResult)> done;
        // Toʻldirilgan boʻlsa yuqoridagi ikkita maydon ishlatilmaydi:
        // ishchi oqim shunchaki shu vazifani bajaradi. Studiya yoʻli shu
        // orqali diktovka bilan bitta navbatda turadi.
        std::function<void()> vazifa;
    };

    mutable std::mutex mu;
    std::condition_variable cv;
    std::deque<Job> queue;
    NutqTili til = NutqTili::Rus;
    std::wstring lugat;
    // Uzoq ish davomida idle boʻshatish toʻxtaydi va til `bandTil` da qotadi.
    bool band = false;
    NutqTili bandTil = NutqTili::Rus;
    int idleSeconds = 180;
    bool preloadQueued = false;
    Soat::time_point lastUse = Soat::now();

    bool stopping = false;
    // `stopping` ning qulfsiz nusxasi — fayl ishi uni har gapdan keyin
    // tekshiradi: ilova yopilayotganda tez toʻxtaydi (E4).
    std::atomic<bool> toxtatilmoqda{false};
    // Ishchi oqim `run()` dan chiqdi — `shutdown` buni chegaralangan kutadi.
    bool tugadi = false;
    std::condition_variable cvTugadi;

    // Xotiradagi model fayli (nullptr — yuklanmagan). Rus va ingliz — bitta fayl.
    const wchar_t* yuklangan = nullptr;

    std::thread worker;

    void run();
    bool tayyorla(std::wstring& xato);
    void bosat(const wchar_t* sabab);
    TranscribeResult ogir(const std::vector<float>& samples);
    void ishlatildi() {
        std::lock_guard<std::mutex> lock(mu);
        lastUse = Soat::now();
    }
};

// ---------------------------------------------------------------- yuklash

bool Engine::Impl::tayyorla(std::wstring& xato) {
    NutqTili kerakli;
    std::string lugatU8;
    {
        std::lock_guard<std::mutex> lock(mu);
        kerakli = band ? bandTil : til;
        lugatU8 = toUtf8(lugat);
    }
    nutq_sozla(modelTilKodi(kerakli), lugatU8.c_str());
    const wchar_t* fayl = modelFayli(kerakli);
    if (yuklangan && std::wstring(yuklangan) == fayl) return true;

    const std::wstring yol = Engine::findModel(kerakli);
    if (yol.empty()) {
        xato = Engine::modelYoqXabari();
        logWrite(std::wstring(L"XATO: model fayllari topilmadi: ") + modelYoli(fayl));
        return false;
    }
    yuklangan = nullptr;
    const auto t0 = Soat::now();
    // Yoʻl UTF-8 da: dvigatel uni oʻzi UTF-16 ga oʻgiradi, kirillcha
    // foydalanuvchi nomlari (C:\Users\Аброр\…) ham ishlaydi.
    if (nutq_yukla(toUtf8(yol).c_str(), toUtf8(modelYoli(kVadFayli)).c_str(), oqimlar()) != 0) {
        logWrite(std::wstring(L"XATO: ") + fayl + L" yuklanmadi: " + toWide(nutq_xato()));
        xato = tr(L"Не удалось загрузить модель. Скачайте Voxly заново.",
                  L"Couldn't load the model. Download Voxly again.");
        return false;
    }
    yuklangan = fayl;
    logWrite(std::wstring(L"model yuklandi: ") + fayl + L", til " + nutqTiliKodi(kerakli) + L", " +
             std::to_wstring(millisekund(t0)) + L" ms, oqimlar: " + std::to_wstring(oqimlar()));
    return true;
}

void Engine::Impl::bosat(const wchar_t* sabab) {
    if (!yuklangan) return;
    nutq_boshat();
    yuklangan = nullptr;
    if (sabab) logWrite(std::wstring(L"model RAM'dan boʻshatildi (") + sabab + L")");
}

// ------------------------------------------------------------ transkripsiya

TranscribeResult Engine::Impl::ogir(const std::vector<float>& samples) {
    TranscribeResult r;
    if (samples.empty()) {
        r.error = tr(L"Звук не записан", L"No audio was recorded");
        return r;
    }
    if (!tayyorla(r.error)) return r;

    const auto t0 = Soat::now();
    char* c = nutq_matn(samples.data(), static_cast<int>(samples.size()));
    r.seconds = millisekund(t0) / 1000.0;
    if (!c) {
        r.error = tr(L"Не удалось распознать", L"Transcription failed");
        logWrite(L"XATO: nutq_matn: " + toWide(nutq_xato()));
        return r;
    }
    r.text = qirqilgan(toWide(c));
    nutq_satr_boshat(c);
    return r;
}

// ------------------------------------------------------------- ishchi oqim

void Engine::Impl::run() {
    for (;;) {
        Job job;
        bool haveJob = false;
        bool yukla = false;
        {
            std::unique_lock<std::mutex> lock(mu);
            // Navbat boʻsh boʻlsa: idle vaqtigacha kutamiz, soʻng modelni
            // RAM'dan boʻshatamiz (macOS'dagi 180 s qoidasi).
            while (queue.empty() && !stopping && !preloadQueued) {
                if (!yuklangan || band) {
                    // Band boʻlsa ham shu yerda kutamiz, lekin taymersiz —
                    // ish tugaganda `setBand(false)` bizni uygʻotadi.
                    cv.wait(lock);
                    continue;
                }
                const auto muddat = lastUse + std::chrono::seconds(idleSeconds);
                if (cv.wait_until(lock, muddat) == std::cv_status::timeout && queue.empty() &&
                    !preloadQueued && !band &&
                    Soat::now() >= lastUse + std::chrono::seconds(idleSeconds)) {
                    bosat(L"ishlatilmadi");
                }
            }
            if (stopping && queue.empty()) break;
            if (!queue.empty()) {
                job = std::move(queue.front());
                queue.pop_front();
                haveJob = true;
            }
            yukla = preloadQueued;
            preloadQueued = false;
        }

        if (!haveJob) {
            std::wstring xato;
            if (yukla) tayyorla(xato);
            ishlatildi();
        } else if (job.vazifa) {
            job.vazifa();
            ishlatildi();
        } else {
            TranscribeResult r = ogir(job.samples);
            ishlatildi();
            if (job.done) job.done(std::move(r));
        }
    }

    bosat(nullptr);
    std::lock_guard<std::mutex> lock(mu);
    tugadi = true;
    cvTugadi.notify_all();
}

// ------------------------------------------------------------------- API

Engine::Engine() : d(new Impl) {
    d->worker = std::thread([this] { d->run(); });
}

Engine::~Engine() {
    shutdown();
    delete d;
}

Engine& Engine::instance() {
    static Engine e;
    return e;
}

std::wstring Engine::findModel(NutqTili til) {
    const std::wstring model = modelYoli(modelFayli(til));
    return fileExists(model) && fileExists(modelYoli(kVadFayli)) ? model : std::wstring();
}

std::wstring Engine::modelYoqXabari() {
    return tr(L"Рядом с Voxly.exe нет папки models. Распакуйте архив целиком и запустите "
              L"Voxly из распакованной папки.",
              L"The models folder is missing next to Voxly.exe. Extract the whole archive and "
              L"start Voxly from the extracted folder.");
}

void Engine::setNutqTili(NutqTili til) {
    std::lock_guard<std::mutex> lock(d->mu);
    d->til = til;
}

NutqTili Engine::nutqTili() const {
    std::lock_guard<std::mutex> lock(d->mu);
    return d->til;
}

void Engine::setLugat(const std::wstring& lugat) {
    std::lock_guard<std::mutex> lock(d->mu);
    d->lugat = lugat;
}

void Engine::setIdleUnloadSeconds(int seconds) {
    std::lock_guard<std::mutex> lock(d->mu);
    d->idleSeconds = std::max(10, seconds);
}

void Engine::preload() {
    {
        std::lock_guard<std::mutex> lock(d->mu);
        if (d->stopping) return;
        d->preloadQueued = true;
    }
    d->cv.notify_one();
}

void Engine::transcribeAsync(std::vector<float> samples,
                             std::function<void(TranscribeResult)> done) {
    {
        std::lock_guard<std::mutex> lock(d->mu);
        if (d->stopping) return;
        d->queue.push_back({std::move(samples), std::move(done), nullptr});
    }
    d->cv.notify_one();
}

TranscribeResult Engine::transcribe(const std::vector<float>& samples) {
    // Sinxron chaqiruv — ishchi oqimga qoʻyib, natijani kutamiz.
    std::mutex m;
    std::condition_variable cv;
    bool ready = false;
    TranscribeResult result;

    transcribeAsync(samples, [&](TranscribeResult r) {
        std::lock_guard<std::mutex> lock(m);
        result = std::move(r);
        ready = true;
        cv.notify_one();
    });

    std::unique_lock<std::mutex> lock(m);
    cv.wait(lock, [&] { return ready; });
    return result;
}

int Engine::transcribeSegments(const std::vector<float>& samples,
                               const std::function<void(int)>& jarayon,
                               const std::function<bool()>& bekor, std::vector<Segment>& chiqish,
                               std::wstring& xato) {
    std::mutex m;
    std::condition_variable cv;
    bool tayyor = false;
    int rc = 1;

    // C callback'lar shu tuzilma orqali ishlaydi. Bekor qilish tekshiruviga
    // «ilova yopilmoqda» qoʻshiladi (E4).
    struct Kontekst {
        const std::function<void(int)>& jarayon;
        const std::function<bool()>& bekor;
        const std::atomic<bool>& yopilmoqda;
        std::vector<Segment>& chiqish;
    } kontekst{jarayon, bekor, d->toxtatilmoqda, chiqish};

    auto vazifa = [&] {
        if (d->tayyorla(xato)) {
            rc = nutq_gaplar(
                samples.data(), static_cast<int>(samples.size()),
                [](const char* matn, double boshi, double oxiri, void* ud) {
                    Segment s;
                    s.matn = qirqilgan(toWide(matn));
                    s.t0 = boshi;
                    s.t1 = oxiri;
                    if (!s.matn.empty())
                        static_cast<Kontekst*>(ud)->chiqish.push_back(std::move(s));
                },
                [](int foiz, void* ud) {
                    const auto* k = static_cast<Kontekst*>(ud);
                    if (k->jarayon) k->jarayon(foiz);
                },
                [](void* ud) -> bool {
                    const auto* k = static_cast<Kontekst*>(ud);
                    return k->yopilmoqda.load() || (k->bekor && k->bekor());
                },
                &kontekst);
            if (rc == 1) {
                xato = tr(L"Не удалось распознать.", L"Transcription failed.");
                logWrite(L"XATO: nutq_gaplar: " + toWide(nutq_xato()));
            }
        }
        std::lock_guard<std::mutex> lock(m);
        tayyor = true;
        cv.notify_one();
    };

    {
        std::lock_guard<std::mutex> lock(d->mu);
        if (d->stopping) {
            xato = tr(L"Приложение закрывается.", L"The app is closing.");
            return 1;
        }
        d->queue.push_back({{}, nullptr, vazifa});
    }
    d->cv.notify_one();

    std::unique_lock<std::mutex> lock(m);
    cv.wait(lock, [&] { return tayyor; });
    return rc;
}

void Engine::setBand(bool band) {
    {
        std::lock_guard<std::mutex> lock(d->mu);
        if (band && !d->band) d->bandTil = d->til;
        d->band = band;
        d->lastUse = Soat::now();  // idle hisobi qaytadan boshlansin
    }
    d->cv.notify_all();
}

void Engine::shutdown() {
    {
        std::lock_guard<std::mutex> lock(d->mu);
        if (d->stopping) return;
        d->stopping = true;
    }
    d->toxtatilmoqda.store(true);
    d->cv.notify_all();
    if (!d->worker.joinable()) return;

    // Chegaralangan kutish (E4): Windows oʻchayotganda jarayon osilib qolmasin.
    // Fayl ishi navbatdagi gapdan keyin toʻxtaydi, diktovka — bir soniyacha.
    std::unique_lock<std::mutex> lock(d->mu);
    if (d->cvTugadi.wait_for(lock, std::chrono::seconds(5), [&] { return d->tugadi; })) {
        lock.unlock();
        d->worker.join();
    } else {
        lock.unlock();
        logWrite(L"ishchi oqim 5 s ichida toʻxtamadi — kutilmaydi");
        d->worker.detach();
    }
}

}  // namespace rubai
