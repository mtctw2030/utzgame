// 注意：此檔為手工整理的 Flutter 官方 windows 模板參考版。
// 正式編譯前，建議在有 Flutter 的環境執行 `flutter create --platforms=windows .`
// 產生官方最新版模板覆蓋本資料夾，再套用本專案的視窗標題等設定。
// 工具函式實作（官方模板標準內容，正式版請以 flutter create 產生為準）
#include "utils.h"
#include <flutter_windows.h>
#include <io.h>
#include <stdio.h>
#include <windows.h>
#include <iostream>

std::vector<std::string> GetCommandLineArguments() {
  int argc;
  wchar_t** argv = ::CommandLineToArgvW(::GetCommandLineW(), &argc);
  std::vector<std::string> argv_strings;
  for (int i = 1; i < argc; i++) {
    argv_strings.push_back(flutter::Utf8FromUtf16(argv[i]));
  }
  ::LocalFree(argv);
  return argv_strings;
}

void CreateAndAttachConsole() {
  if (::AllocConsole()) {
    FILE* unused;
    if (freopen_s(&unused, "CONOUT$", "w", stdout)) {}
    if (freopen_s(&unused, "CONOUT$", "w", stderr)) {}
    std::ios::sync_with_stdio();
    FlutterDesktopResyncOutputStreams();
  }
}
