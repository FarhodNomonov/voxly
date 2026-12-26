// Umumiy yordamchilar: matn kodlash, yoʻllar, log.
#pragma once

#include <string>
#include <vector>

namespace rubai {

// ---- Matn kodlash --------------------------------------------------------
// Windows'da ichkarida hamma joyda wstring (UTF-16), C kutubxonalari bilan
// muloqotda UTF-8. Bu ikkalasi orasidagi koʻprik.
std::string toUtf8(const std::wstring& w);
std::wstring toWide(const std::string& s);

// ---- Yoʻllar -------------------------------------------------------------

// Ilova .exe joylashgan papka (oxirida \ yoʻq).
std::wstring exeDir();

// %APPDATA%\Voxly — sozlamalar. Papka yaratiladi.
std::wstring appDataDir();

// %LOCALAPPDATA%\Voxly — log va vaqtinchalik fayllar. Papka yaratiladi.
std::wstring localAppDataDir();

bool fileExists(const std::wstring& path);
bool ensureDir(const std::wstring& path);

// ---- Log -----------------------------------------------------------------
// %LOCALAPPDATA%\Voxly\dictation.log ga yozadi (thread-safe).
// macOS versiyasidagi RubaiLog bilan bir xil vazifa.
void logInit();
void logWrite(const std::wstring& msg);
std::wstring logPath();

}  // namespace rubai
