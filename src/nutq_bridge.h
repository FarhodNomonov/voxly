// tinyasr ustidagi C shim (`nutq_bridge.c`): model yuklash, diktovka va fayl
// transkripsiyasi. Swift unga `Bridging.h` orqali kiradi. Windows hali
// whisper.cpp'da (`whisper_bridge.h`) — u ham shu faylga oʻtkaziladi.
//
// Ip-xavfsiz EMAS: hamma chaqiruv bitta navbatdan (`nutq.swift`, `q`).
#ifndef NUTQ_BRIDGE_H
#define NUTQ_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Model (.tzf) va Silero VAD (.onnx) ni yuklaydi, oldingisini boʻshatadi.
// 0 — muvaffaqiyat; aks holda sababi `nutq_xato()` da.
int nutq_yukla(const char *model, const char *vad, int oqimlar);
void nutq_boshat(void);

// Til — modeldagi kod («ru», «en», «uz-Latin-Russian»). Lugʻat — foydalanuvchi
// ismlari va atamalari, vergul bilan (boʻsh yoki NULL — yoʻq). Keyingi
// transkripsiyadan amal qiladi.
void nutq_sozla(const char *til, const char *lugat);

// 16 kHz mono float32 → tayyor matn. Boʻsh satr — nutq yoʻq, NULL — xato.
// Natija malloc — `nutq_satr_boshat`.
char *nutq_matn(const float *namunalar, int n);
void nutq_satr_boshat(char *s);

// Har gap (≤ 20 s) uchun: matn faqat chaqiruv davomida yashaydi, vaqt — soniya.
typedef void (*nutq_gap_cb)(const char *matn, double boshi, double oxiri, void *ud);
typedef void (*nutq_jarayon_cb)(int foiz, void *ud);
typedef bool (*nutq_bekor_cb)(void *ud);
// 0 — muvaffaqiyat, 1 — xato, 2 — bekor qilingan.
int nutq_gaplar(const float *namunalar, int n, nutq_gap_cb gap, nutq_jarayon_cb jarayon,
                nutq_bekor_cb bekor, void *ud);

// Oxirgi xato (inglizcha, log uchun). Hech qachon NULL emas.
const char *nutq_xato(void);

#ifdef __cplusplus
}
#endif

#endif
