// tinyasr natijasini tayyor matnga aylantirish — sof C, dvigatelsiz va
// tizim chaqiruvlarisiz. macOS (`src/build.sh`) hozir ishlatadi, Windows
// tinyasr'ga oʻtganda ham SHU fayl kompilyatsiya qilinadi: qoida bitta joyda
// turadi, ikki platforma bir xil matn beradi. Testlar: `tests/test_nutq_matn.swift`.
//
// Hamma satrlar UTF-8. Qaytgan `char *` — malloc, chaqiruvchi `free` qiladi;
// NULL — xotira yetmadi (yoki kirish NULL).
#ifndef NUTQ_MATN_H
#define NUTQ_MATN_H

#ifdef __cplusplus
extern "C" {
#endif

// tinyasr boʻlagining JSON'i ([{"text","start","end","join"?}, …]) → oddiy
// matn: soʻzlar bitta boʻshliq bilan, `join` li soʻz oldingisiga yopishib.
// `*boshi`, `*oxiri` — birinchi soʻzning boshi va oxirgisining oxiri (soniya);
// soʻz yoʻq boʻlsa tegilmaydi. `*yopishadi` — birinchi soʻzda `join` bormi.
char *nutq_json_matn(const char *json, double *boshi, double *oxiri, int *yopishadi);

// Oʻzbek matni: yangi lotin alifbosi (ş ç ö ğ — model shunday yozadi) →
// amaldagi imlo (sh ch oʻ gʻ, U+02BB). Bosh harf: soʻz butunlay bosh
// harflarda boʻlsa «SH», aks holda «Sh».
char *nutq_uz_imlo(const char *matn);

// Teskarisi — lugʻat uchun: foydalanuvchi «Shahzod» deb yozadi, modelning
// belgilari esa «Şahzod».
char *nutq_uz_model(const char *matn);

// Diktovka oxiridagi «...» → «.»: model gap tugamagan deb hisoblasa uch nuqta
// qoʻyadi, lekin foydalanuvchi toʻxtatish tugmasini bosgan — gap tugagan.
// Joyida ishlaydi.
void nutq_uch_nuqta(char *matn);

// Lugʻat (vergul yoki yangi qator bilan ajratilgan soʻz va iboralar) →
// tinyasr «title» matni: iboralar « - » bilan ajraladi, shunda dvigatel
// qoʻshni yozuvlardan soxta juft soʻz yasamaydi.
char *nutq_lugat_asosiy(const char *lugat);

// Lugʻatdagi bosh harfli kirill soʻzlarining kelishik shakllari (Улугбек →
// Улугбека Улугбеку Улугбеком Улугбеке). Dvigatel shaklni alohida soʻz deb
// biladi: faqat «Улугбек» berilsa «улукбека» tuzalmasdi (oʻlchangan, 26.12.2026).
char *nutq_lugat_shakllar(const char *lugat);

// Matndagi lugʻat soʻzlariga foydalanuvchi yozgan bosh/kichik harfni qaytaradi:
// «улугбека» → «Улугбека», «voxly» → «Voxly». Qoʻshimchaga (4 harfgacha) faqat
// 5 harfli va undan uzun soʻzlarda ruxsat; `qoshimcha` = 0 boʻlsa (ingliz
// tili) faqat aynan mos kelgani almashadi.
char *nutq_lugat_harflar(const char *matn, const char *lugat, int qoshimcha);

#ifdef __cplusplus
}
#endif

#endif
