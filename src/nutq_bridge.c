// tinyasr ustidan C shim. Interfeys izohlari — `nutq_bridge.h` da, matn
// qoidalari — `nutq_matn.c` da.
//
// whisper koʻprigidan farqi: VAD, uzun ovozni gaplarga boʻlish va jimlikni
// tashlash dvigatelning OʻZIDA — bu yerda boʻlaklash, halqa toʻxtatgichi va
// oyna hisobi kerak emas.

#include "nutq_bridge.h"
#include "nutq_matn.h"
#include "tinyasr.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Nurli qidiruv kengligi — dvigatelning standarti. 8 va 16 oʻlchandi: xatolar
// soni oʻzgarmadi, 16 da vaqt uch baravar.
#define NUR 4
// Lugʻat kuchi. Oʻlchov (26.12.2026, 9 jumla): 1,3 — ismlarning yarmi, 2 —
// hammasi, qolgan matn oʻzgarmadi; 4 — ortiqcha soʻzlar, 6 — ism takrorlanib ketadi.
#define LUGAT_KUCHI 2.0f
// Ovoz chetlaridagi jimlik. Tugma bosilishi bilan boshlangan 0,4–0,7 s lik
// soʻzni («Да», «Хорошо») VAD jimliksiz eshitmaydi — matn boʻsh chiqardi.
// 300 + 300 ms da hammasi tanildi, 600 ms va undan koʻpda «Да» yana yoʻqoldi.
#define CHET 4800
// Faylni shu boʻlaklar bilan beramiz: dvigatel eskisini tashlab boradi,
// soatlik yozuvda ham xotira oʻzgarmaydi.
#define BOLAK (30 * 16000)

static tinyasr_models *g_model = NULL;
static char g_xato[256] = "";
static char g_til[32] = "ru";
static char *g_lugat = NULL;     // foydalanuvchi yozganidek
static char *g_asosiy = NULL;    // dvigatelga: soʻz va iboralar
static char *g_shakllar = NULL;  // dvigatelga: kelishik shakllari

static const float jimlik[CHET] = {0};

static void xato(const char *m) { snprintf(g_xato, sizeof(g_xato), "%s", m); }
static int ozbekmi(void) { return strncmp(g_til, "uz", 2) == 0; }

const char *nutq_xato(void) { return g_xato; }
void nutq_satr_boshat(char *s) { free(s); }

int nutq_yukla(const char *model, const char *vad, int oqimlar) {
    nutq_boshat();
    g_xato[0] = '\0';
    g_model = tinyasr_load_file(model, vad, g_xato, sizeof(g_xato));
    if (!g_model) {
        if (!g_xato[0]) xato("tinyasr_load_file failed");
        return 1;
    }
    tinyasr_set_threads(g_model, oqimlar > 0 ? (uint32_t)oqimlar : 1);
    return 0;
}

void nutq_boshat(void) {
    tinyasr_free(g_model);
    g_model = NULL;
}

void nutq_sozla(const char *til, const char *lugat) {
    snprintf(g_til, sizeof(g_til), "%s", til && til[0] ? til : "ru");
    free(g_lugat);
    free(g_asosiy);
    free(g_shakllar);
    g_lugat = g_asosiy = g_shakllar = NULL;
    if (!lugat || !lugat[0]) return;
    g_lugat = strdup(lugat);
    // Xotira yetmasa — NULL qoladi: diktovka lugʻatsiz ishlayveradi.
    char *model_uchun = ozbekmi() ? nutq_uz_model(lugat) : strdup(lugat);
    g_asosiy = nutq_lugat_asosiy(model_uchun);
    if (!ozbekmi()) g_shakllar = nutq_lugat_shakllar(model_uchun);
    free(model_uchun);
}

static tinyasr_file *och(void) {
    if (!g_model) {
        xato("model not loaded");
        return NULL;
    }
    g_xato[0] = '\0';
    tinyasr_file *f = tinyasr_file_new(g_model, g_til, NUR, g_xato, sizeof(g_xato));
    if (!f) return NULL;
    if (g_asosiy && g_asosiy[0])
        tinyasr_file_set_context(f, g_asosiy, NULL, g_shakllar, LUGAT_KUCHI);
    return f;
}

// Imlo va lugʻat harflari. `matn` ni oʻzi boʻshatadi.
static char *bezat(char *matn) {
    if (matn && ozbekmi()) {
        char *t = nutq_uz_imlo(matn);
        free(matn);
        matn = t;
    }
    if (matn && g_lugat) {
        char *t = nutq_lugat_harflar(matn, g_lugat, strcmp(g_til, "en") != 0);
        free(matn);
        matn = t;
    }
    return matn;
}

// Gapni matn oxiriga ulaydi. 0 — muvaffaqiyat.
static int ula(char **matn, size_t *n, const char *gap, int yopishadi) {
    const size_t l = strlen(gap);
    if (!l) return 0;
    char *t = realloc(*matn, *n + l + 2);
    if (!t) return 1;
    if (*n && !yopishadi) t[(*n)++] = ' ';
    memcpy(t + *n, gap, l + 1);
    *n += l;
    *matn = t;
    return 0;
}

char *nutq_matn(const float *namunalar, int n) {
    if (!namunalar || n <= 0) {
        xato("no samples");
        return NULL;
    }
    tinyasr_file *f = och();
    if (!f) return NULL;
    tinyasr_file_push(f, jimlik, CHET);
    tinyasr_file_push(f, namunalar, (size_t)n);
    tinyasr_file_push(f, jimlik, CHET);
    tinyasr_file_finish(f);

    char *matn = calloc(1, 1);
    size_t uz = 0;
    int yomon = !matn;
    for (const char *j; !yomon && (j = tinyasr_file_next(f));) {
        int yopishadi = 0;
        char *gap = nutq_json_matn(j, NULL, NULL, &yopishadi);
        yomon = !gap || ula(&matn, &uz, gap, yopishadi);
        free(gap);
    }
    tinyasr_file_free(f);
    if (!yomon) {
        nutq_uch_nuqta(matn);
        matn = bezat(matn);
        yomon = !matn;
    }
    if (yomon) {
        free(matn);
        xato("out of memory");
        return NULL;
    }
    return matn;
}

int nutq_gaplar(const float *namunalar, int n, nutq_gap_cb gap, nutq_jarayon_cb jarayon,
                nutq_bekor_cb bekor, void *ud) {
    if (!namunalar || n <= 0) {
        xato("no samples");
        return 1;
    }
    tinyasr_file *f = och();
    if (!f) return 1;
    int rc = 0;
    // Oxirgi marta (i >= n) — chet jimligi va yakun.
    for (int i = 0, oxirgi = 0; !rc && !oxirgi;) {
        const int m = n - i < BOLAK ? n - i : BOLAK;
        tinyasr_file_push(f, namunalar + i, (size_t)m);
        i += m;
        if (i >= n) {
            tinyasr_file_push(f, jimlik, CHET);
            tinyasr_file_finish(f);
            oxirgi = 1;
        }
        while (!rc) {
            if (bekor && bekor(ud)) {
                rc = 2;
                break;
            }
            const char *j = tinyasr_file_next(f);
            if (!j) break;
            double t0 = 0, t1 = 0;
            char *matn = bezat(nutq_json_matn(j, &t0, &t1, NULL));
            if (!matn) {
                xato("out of memory");
                rc = 1;
                break;
            }
            if (matn[0] && gap) gap(matn, t0, t1, ud);
            free(matn);
            if (jarayon) {
                const int p = (int)(tinyasr_file_position(f) * 16000.0 / n * 100.0);
                jarayon(p > 100 ? 100 : p < 0 ? 0 : p, ud);
            }
        }
    }
    tinyasr_file_free(f);
    if (rc == 2) xato("cancelled");
    return rc;
}
