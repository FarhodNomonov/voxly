// Izohlar — `nutq_matn.h` da. Bu yerda faqat amalga oshirish.

#include "nutq_matn.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

// ---- Oʻsadigan satr ---------------------------------------------------------

typedef struct {
    char *p;
    size_t n, sigim;
    int xato;
} satr;

static void qosh_n(satr *s, const char *t, size_t l) {
    if (s->xato) return;
    if (s->n + l + 1 > s->sigim) {
        size_t yangi = (s->n + l + 1) * 2 + 64;
        char *q = realloc(s->p, yangi);
        if (!q) {
            s->xato = 1;
            return;
        }
        s->p = q;
        s->sigim = yangi;
    }
    if (l) memcpy(s->p + s->n, t, l);
    s->n += l;
    s->p[s->n] = '\0';
}
static void qosh(satr *s, const char *t) { qosh_n(s, t, strlen(t)); }

static char *yakunla(satr *s) {
    qosh_n(s, "", 0);  // boʻsh natija ham satr
    if (!s->xato) return s->p;
    free(s->p);
    return NULL;
}

// ---- UTF-8 ------------------------------------------------------------------

// Bitta belgini oʻqiydi, uzunligini (1–4 bayt) qaytaradi. Buzuq bayt — bitta
// belgi deb olinadi: matn hech qachon yoʻqolmaydi.
static int oqi(const char *s, uint32_t *cp) {
    const unsigned char *b = (const unsigned char *)s;
    if (b[0] < 0x80) {
        *cp = b[0];
        return b[0] ? 1 : 0;
    }
    int l = b[0] >= 0xF0 ? 4 : b[0] >= 0xE0 ? 3 : b[0] >= 0xC0 ? 2 : 1;
    if (l == 1) {
        *cp = 0xFFFD;
        return 1;
    }
    uint32_t c = b[0] & (0xFF >> (l + 1));
    for (int i = 1; i < l; i++) {
        if ((b[i] & 0xC0) != 0x80) {
            *cp = 0xFFFD;
            return 1;
        }
        c = (c << 6) | (b[i] & 0x3F);
    }
    *cp = c;
    return l;
}

static uint32_t kichik(uint32_t c) {
    if (c >= 'A' && c <= 'Z') return c + 32;
    if (c >= 0x410 && c <= 0x42F) return c + 32;             // А–Я
    if (c >= 0x400 && c <= 0x40F) return c + 80;             // Ё, Ў …
    if (c >= 0x490 && c <= 0x4FF) return c & 1 ? c : c + 1;  // Ғ Қ Ҳ
    if (c >= 0xC0 && c <= 0xDE && c != 0xD7) return c + 32;  // Ö Ç
    if (c >= 0x100 && c <= 0x17F) return c & 1 ? c : c + 1;  // Ş Ğ
    return c;
}
static int kirill(uint32_t c) { return c >= 0x400 && c <= 0x4FF; }
// Apostroflar ham soʻz ichi: «oʻ», «gʻ», «don't».
static int harf(uint32_t c) {
    return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
           (c >= 0xC0 && c <= 0x24F && c != 0xD7 && c != 0xF7) || kirill(c) || c == '\'' ||
           c == 0x2BB || c == 0x2BC || c == 0x2018 || c == 0x2019;
}
static int bosh(uint32_t c) { return kichik(c) != c; }

// ---- JSON -------------------------------------------------------------------

static int hex4(const char *p) {
    int v = 0;
    for (int i = 0; i < 4; i++) {
        char c = p[i];
        int d = c >= '0' && c <= '9'   ? c - '0'
                : c >= 'a' && c <= 'f' ? c - 'a' + 10
                : c >= 'A' && c <= 'F' ? c - 'A' + 10
                                       : -1;
        if (d < 0) return -1;
        v = v * 16 + d;
    }
    return v;
}

// Qoʻshtirnoq ichidagi JSON satri → `s`. `p` ochuvchi qoʻshtirnoqdan keyin;
// yopuvchidan keyingi joy qaytadi.
static const char *json_satr(const char *p, satr *s) {
    while (*p && *p != '"') {
        if (*p != '\\') {
            const char *b = p;
            while (*p && *p != '"' && *p != '\\') p++;
            qosh_n(s, b, (size_t)(p - b));
            continue;
        }
        p++;
        if (*p == 'u') {
            int v = hex4(p + 1);
            if (v < 0) return p;
            // Dvigatel \u ni faqat boshqaruv belgilari uchun yozadi (< 0x20) —
            // matnda ular boʻshliq.
            qosh_n(s, v < 0x20 ? " " : "?", 1);
            p += 5;
        } else if (*p) {
            char c = *p == 'n' || *p == 't' || *p == 'r' ? ' ' : *p;
            qosh_n(s, &c, 1);
            p++;
        }
    }
    return *p ? p + 1 : p;
}

char *nutq_json_matn(const char *json, double *boshi, double *oxiri, int *yopishadi) {
    if (!json) return NULL;
    satr s = {0};
    int birinchi = 1;
    const char *p = json;
    while ((p = strstr(p, "{\"text\":\""))) {
        satr w = {0};
        p = json_satr(p + 9, &w);
        double t0 = 0, t1 = 0;
        // strtod emas: u tizim tiliga (vergul/nuqta) bogʻliq.
        for (int k = 0; k < 2; k++) {
            const char *kalit = k ? ",\"end\":" : ",\"start\":";
            size_t kl = strlen(kalit);
            if (strncmp(p, kalit, kl) != 0) break;
            p += kl;
            double v = 0, ulush = 1;
            int kasr = 0;
            for (; (*p >= '0' && *p <= '9') || *p == '.'; p++) {
                if (*p == '.') {
                    kasr = 1;
                    continue;
                }
                v = v * 10 + (*p - '0');
                if (kasr) ulush *= 10;
            }
            *(k ? &t1 : &t0) = v / ulush;
        }
        const int join = strncmp(p, ",\"join\":true", 12) == 0;
        if (w.n) {
            if (birinchi) {
                if (boshi) *boshi = t0;
                if (yopishadi) *yopishadi = join;
            } else if (!join) {
                qosh(&s, " ");
            }
            if (oxiri) *oxiri = t1;
            qosh_n(&s, w.p, w.n);
            birinchi = 0;
        }
        if (w.xato) s.xato = 1;
        free(w.p);
    }
    return yakunla(&s);
}

// ---- Oʻzbek imlosi ----------------------------------------------------------

char *nutq_uz_imlo(const char *t) {
    if (!t) return NULL;
    satr s = {0};
    uint32_t oldingi = 0;
    while (*t) {
        uint32_t c, k;
        int l = oqi(t, &c);
        oqi(t + l, &k);
        // Katta harfli qoʻshni — butun soʻz bosh harflarda («ŞAHAR» → «SHAHAR»).
        const int katta = (harf(k) && bosh(k)) || (!harf(k) && harf(oldingi) && bosh(oldingi));
        switch (c) {
            case 0x15F: qosh(&s, "sh"); break;
            case 0x15E: qosh(&s, katta ? "SH" : "Sh"); break;
            case 0xE7: qosh(&s, "ch"); break;
            case 0xC7: qosh(&s, katta ? "CH" : "Ch"); break;
            case 0xF6: qosh(&s, "o\xCA\xBB"); break;
            case 0xD6: qosh(&s, "O\xCA\xBB"); break;
            case 0x11F: qosh(&s, "g\xCA\xBB"); break;
            case 0x11E: qosh(&s, "G\xCA\xBB"); break;
            default: qosh_n(&s, t, (size_t)l);
        }
        oldingi = c;
        t += l;
    }
    return yakunla(&s);
}

char *nutq_uz_model(const char *t) {
    if (!t) return NULL;
    satr s = {0};
    while (*t) {
        uint32_t c, k;
        int l = oqi(t, &c);
        int l2 = oqi(t + l, &k);
        const char *y = NULL;
        if (k == 'h' || k == 'H') {
            y = c == 's'   ? "\xC5\x9F"
                : c == 'S' ? "\xC5\x9E"
                : c == 'c' ? "\xC3\xA7"
                : c == 'C' ? "\xC3\x87"
                           : NULL;
        } else if (k == '\'' || k == '`' || k == 0x2BB || k == 0x2BC || k == 0x2018 ||
                   k == 0x2019) {
            y = c == 'o'   ? "\xC3\xB6"
                : c == 'O' ? "\xC3\x96"
                : c == 'g' ? "\xC4\x9F"
                : c == 'G' ? "\xC4\x9E"
                           : NULL;
        }
        if (y) {
            qosh(&s, y);
            l += l2;
        } else {
            qosh_n(&s, t, (size_t)l);
        }
        t += l;
    }
    return yakunla(&s);
}

void nutq_uch_nuqta(char *m) {
    if (!m) return;
    size_t n = strlen(m);
    while (n && m[n - 1] == ' ') n--;
    if (n > 3 && memcmp(m + n - 3, "...", 3) == 0) {
        n -= 2;
    } else if (n > 3 && memcmp(m + n - 3, "\xE2\x80\xA6", 3) == 0) {  // …
        n -= 2;
        m[n - 1] = '.';
    } else {
        m[n] = '\0';
        return;
    }
    // «Да?...» → «Да?», «Да,...» → «Да.»
    if (n > 1 && (m[n - 2] == '?' || m[n - 2] == '!'))
        n--;
    else if (n > 1 && m[n - 2] == ',')
        m[--n - 1] = '.';
    m[n] = '\0';
}

// ---- Lugʻat -----------------------------------------------------------------

// Navbatdagi yozuv: vergul, nuqta-vergul yoki yangi qator bilan ajralgan,
// chetdagi boʻshliqlarsiz. Uzunligi qaytadi, `*p` keyingisiga suriladi; tugasa 0.
static size_t yozuv(const char **p, const char **b) {
    while (**p) {
        const char *q = *p;
        size_t l = strcspn(q, ",;\n\r");
        *p = q + l + (q[l] ? 1 : 0);
        while (l && (*q == ' ' || *q == '\t')) {
            q++;
            l--;
        }
        while (l && (q[l - 1] == ' ' || q[l - 1] == '\t')) l--;
        if (l) {
            *b = q;
            return l;
        }
    }
    return 0;
}

char *nutq_lugat_asosiy(const char *lugat) {
    if (!lugat) return NULL;
    satr s = {0};
    const char *b;
    for (size_t l; (l = yozuv(&lugat, &b));) {
        if (s.n) qosh(&s, " - ");
        qosh_n(&s, b, l);
    }
    return yakunla(&s);
}

char *nutq_lugat_shakllar(const char *lugat) {
    if (!lugat) return NULL;
    satr s = {0};
    const char *b;
    for (size_t l; (l = yozuv(&lugat, &b));) {
        // Faqat bitta soʻz, kirill, bosh harfdan, kamida 4 harf.
        uint32_t c, birinchi = 0, oldingi = 0, oxirgi = 0;
        int n = 0, togri = 1, ol = 0;
        for (size_t i = 0; i < l; i += (size_t)ol) {
            ol = oqi(b + i, &c);
            if (!ol) break;
            if (!kirill(c)) togri = 0;
            if (!n++) birinchi = c;
            oldingi = oxirgi;
            oxirgi = kichik(c);
        }
        if (!togri || n < 4 || !bosh(birinchi)) continue;
        // Undosh: -а -у -ом -е; а: -ы -у -ой -е; я: -и -ю -ей -е; й: -я -ю -ем -е.
        // Rus imlosi: ж ч ш щ ц dan keyin -ем/-ей, г к х ж ч ш щ dan keyin -и.
        const uint32_t h = oxirgi == 0x430 ? oldingi : oxirgi;
        const int shovqinli = h >= 0x446 && h <= 0x449, j = h == 0x436;  // ц ч ш щ; ж
        const int yumshoq = shovqinli || j;
        const int ii = (shovqinli && h != 0x446) || j || h == 0x433 || h == 0x43A || h == 0x445;
        const char *q[4] = {"а", "у", yumshoq ? "ем" : "ом", "е"};
        size_t ozak = l;
        if (oxirgi == 0x430) {  // а
            q[0] = ii ? "и" : "ы";
            q[2] = yumshoq ? "ей" : "ой";
            ozak -= 2;
        } else if (oxirgi == 0x44F) {  // я
            q[0] = "и";
            q[1] = "ю";
            q[2] = "ей";
            ozak -= 2;
        } else if (oxirgi == 0x439) {  // й
            q[0] = "я";
            q[1] = "ю";
            q[2] = "ем";
            ozak -= 2;
        } else if (oxirgi == 0x435 || oxirgi == 0x438 || (oxirgi >= 0x44A && oxirgi <= 0x44E) ||
                   oxirgi == 0x43E || oxirgi == 0x443 || oxirgi == 0x451) {
            continue;  // boshqa unli, ь, ъ — turlanmaydi
        }
        for (int k = 0; k < 4; k++) {
            if (s.n) qosh(&s, " ");
            qosh_n(&s, b, ozak);
            qosh(&s, q[k]);
        }
    }
    return yakunla(&s);
}

// `t` boshidagi ibora `b` (uzunligi `l`) bilan harf kattaligidan qatʼi nazar
// mosmi. Mos boʻlsa — `t` dagi bayt uzunligi, aks holda 0.
static size_t mos(const char *t, const char *b, size_t l) {
    size_t i = 0, j = 0;
    while (j < l) {
        uint32_t c1, c2;
        int l1 = oqi(t + i, &c1), l2 = oqi(b + j, &c2);
        if (!l1 || kichik(c1) != kichik(c2)) return 0;
        i += (size_t)l1;
        j += (size_t)l2;
    }
    return i;
}

char *nutq_lugat_harflar(const char *t, const char *lugat, int qoshimcha) {
    if (!t) return NULL;
    satr s = {0};
    uint32_t oldingi = 0;
    while (*t) {
        uint32_t c;
        int l = oqi(t, &c);
        size_t olindi = 0;
        if (lugat && harf(c) && !harf(oldingi)) {
            const char *p = lugat, *b;
            const char *eng = NULL;
            size_t eng_l = 0;
            for (size_t n; (n = yozuv(&p, &b));) {
                size_t m = mos(t, b, n);
                if (m <= olindi) continue;  // eng uzun mos keladigani olinadi
                int harflar = 0, boshmi = 0, dum = 0, ol;
                for (size_t i = 0; i < n; i += (size_t)ol) {
                    ol = oqi(b + i, &c);
                    if (!ol) break;
                    harflar++;
                    boshmi |= bosh(c);
                }
                for (const char *q = t + m; (ol = oqi(q, &c)) && harf(c); q += ol) dum++;
                if (!boshmi || (dum && (!qoshimcha || harflar < 5 || dum > 4))) continue;
                olindi = m;
                eng = b;
                eng_l = n;
            }
            if (olindi) {
                qosh_n(&s, eng, eng_l);
                t += olindi;
                oldingi = 'x';  // soʻz ichi: dumda qayta qidirilmasin
                continue;
            }
        }
        oqi(t, &c);
        qosh_n(&s, t, (size_t)l);
        oldingi = c;
        t += l;
    }
    return yakunla(&s);
}
