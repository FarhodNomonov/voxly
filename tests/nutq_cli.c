// Nutq yadrosini ilovasiz sinash: ilovadagi AYNAN shu koʻprik (`nutq_bridge.c`)
// WAV fayllar ustida. Yigʻish va ishga tushirish — `scripts/nutq-sinov.sh`.
//   nutq_cli <modellar-papkasi> <ru|en|uz> <lugʻat> matn|gap|bekor <fayl.wav …>
#include "nutq_bridge.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

static double hozir(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}

// 16 kHz mono s16le.
static float *wav(const char *yol, int *n) {
    FILE *f = fopen(yol, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long L = ftell(f);
    rewind(f);
    unsigned char *b = malloc((size_t)L);
    if (!b || fread(b, 1, (size_t)L, f) != (size_t)L) { fclose(f); free(b); return NULL; }
    fclose(f);
    unsigned u = 0;
    long o = 12;
    while (o + 8 <= L && memcmp(b + o, "data", 4)) { memcpy(&u, b + o + 4, 4); o += 8 + (long)u; }
    if (o + 8 > L) { free(b); return NULL; }
    memcpy(&u, b + o + 4, 4);
    if ((long)u > L - o - 8) u = (unsigned)(L - o - 8);
    *n = (int)(u / 2);
    float *s = malloc(sizeof(float) * (size_t)(*n + 1));
    for (int i = 0; s && i < *n; i++) { short v; memcpy(&v, b + o + 8 + 2 * i, 2); s[i] = v / 32768.f; }
    free(b);
    return s;
}

static int gaplar = 0, oxirgi_foiz = -1, foiz_xato = 0;
static double oxirgi = 0;
static void gap(const char *m, double a, double b, void *ud) {
    (void)ud;
    if (gaplar < 4 || a < oxirgi - 0.01) printf("  [%7.2f – %7.2f]%s %s\n", a, b, a < oxirgi - 0.01 ? " VAQT ORQAGA!" : "", m);
    oxirgi = b;
    gaplar++;
}
static void foiz(int p, void *ud) { (void)ud; if (p < oxirgi_foiz) foiz_xato = 1; oxirgi_foiz = p; }
static bool bekor(void *ud) { return *(int *)ud && gaplar >= 3; }

int main(int c, char **v) {
    if (c < 6) return 2;
    char model[1024], vad[1024];
    snprintf(model, sizeof model, "%s/%s", v[1], strcmp(v[2], "uz") ? "en-ru-uk.tzf" : "uz.tzf");
    snprintf(vad, sizeof vad, "%s/silero_vad.onnx", v[1]);
    double t = hozir();
    if (nutq_yukla(model, vad, 4)) { printf("XATO: %s\n", nutq_xato()); return 1; }
    printf("model: %.0f ms\n", (hozir() - t) * 1e3);
    nutq_sozla(strcmp(v[2], "uz") ? v[2] : "uz-Latin-Russian", v[3]);
    for (int i = 5; i < c; i++) {
        int n = 0;
        float *s = wav(v[i], &n);
        const char *nom = strrchr(v[i], '/') ? strrchr(v[i], '/') + 1 : v[i];
        if (!s) { printf("%s: ochilmadi\n", nom); continue; }
        t = hozir();
        if (!strcmp(v[4], "matn")) {
            char *m = nutq_matn(s, n);
            printf("%-20s %5.1fs %5.0fms  %s\n", nom, n / 16000.0, (hozir() - t) * 1e3, m ? m : nutq_xato());
            nutq_satr_boshat(m);
        } else {
            int b = !strcmp(v[4], "bekor");
            gaplar = 0; oxirgi = 0; oxirgi_foiz = -1;
            int rc = nutq_gaplar(s, n, gap, foiz, bekor, &b);
            printf("%s: %.0f s ovoz, %.1f s ishlov, %d gap, natija=%d, foiz=%d%s\n", nom, n / 16000.0, hozir() - t,
                   gaplar, rc, oxirgi_foiz, foiz_xato ? " FOIZ ORQAGA!" : "");
        }
        free(s);
    }
    nutq_boshat();
    struct rusage r;
    getrusage(RUSAGE_SELF, &r);
    printf("xotira choʻqqisi: %.0f MB\n", r.ru_maxrss / 1e6);
    return 0;
}
