// `nutq_matn.c` testlari: dvigatel JSON'i, oʻzbek imlosi, lugʻat. Fayl macOS
// bilan umumiy va toʻliq testlari oʻsha yerda (`tests/test_nutq_matn.swift`);
// bu yerda — Windows kompilyatori va C kutubxonasi ham xuddi shu natijani
// berishining isboti.
#include "../../src/nutq_matn.h"

#include <cstdlib>
#include <string>

namespace kotib_test {
void tekshir(const std::wstring& nom, bool shart);
}  // namespace kotib_test

using kotib_test::tekshir;

namespace {

std::string satr(char* c) {
    std::string s = c ? c : "<NULL>";
    std::free(c);
    return s;
}

}  // namespace

void nutqTestlari() {
    double t0 = -1, t1 = -1;
    int yopishadi = -1;
    tekshir(L"nutq: JSON — soʻzlar",
            satr(nutq_json_matn("[{\"text\":\"Привет,\",\"start\":0.52,\"end\":0.90},"
                                "{\"text\":\"как\",\"start\":1.00,\"end\":1.24}]",
                                &t0, &t1, &yopishadi)) == "Привет, как");
    // Kasr ajratgichi lokalga bogʻliq boʻlmasin (ru/uz Windows'da — vergul).
    tekshir(L"nutq: JSON — vaqt", t0 == 0.52 && t1 == 1.24 && yopishadi == 0);
    tekshir(L"nutq: JSON — join",
            satr(nutq_json_matn("[{\"text\":\"a\",\"start\":0.00,\"end\":1.00},"
                                "{\"text\":\"b\",\"start\":1.00,\"end\":2.00,\"join\":true}]",
                                nullptr, nullptr, nullptr)) == "ab");
    tekshir(L"nutq: JSON — boʻsh", satr(nutq_json_matn("[]", nullptr, nullptr, nullptr)).empty());

    tekshir(L"nutq: oʻzbek imlosi", satr(nutq_uz_imlo("Şahar yaxşimi, zör, çiqdi, bağ")) ==
                                        "Shahar yaxshimi, zoʻr, chiqdi, bagʻ");
    tekshir(L"nutq: imlo teskarisi", satr(nutq_uz_model("Shahzod, O'g'il")) == "Şahzod, Öğil");

    std::string gap = "Да...";
    nutq_uch_nuqta(gap.data());
    tekshir(L"nutq: oxirgi uch nuqta", std::string(gap.c_str()) == "Да.");

    tekshir(L"nutq: lugʻat iboralari",
            satr(nutq_lugat_asosiy(" Улугбек, Claude Code ;\n Voxly,, ")) ==
                "Улугбек - Claude Code - Voxly");
    tekshir(L"nutq: kelishik shakllari",
            satr(nutq_lugat_shakllar("Улугбек, Ольга")) ==
                "Улугбека Улугбеку Улугбеком Улугбеке Ольги Ольгу Ольгой Ольге");
    tekshir(L"nutq: lugʻat harflari",
            satr(nutq_lugat_harflar("жду улугбека в voxly", "Улугбек, Voxly", 1)) ==
                "жду Улугбека в Voxly");
}
