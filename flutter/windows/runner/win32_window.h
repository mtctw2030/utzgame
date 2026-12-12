// 注意：此檔為手工整理的 Flutter 官方 windows 模板參考版。
// 正式編譯前，建議在有 Flutter 的環境執行 `flutter create --platforms=windows .`
// 產生官方最新版模板覆蓋本資料夾，再套用本專案的視窗標題等設定。
// Win32 視窗基底類別宣告（官方模板標準內容，正式版請以 flutter create 產生為準）
#ifndef RUNNER_WIN32_WINDOW_H_
#define RUNNER_WIN32_WINDOW_H_
#include <windows.h>
#include <functional>
#include <memory>
#include <string>

class Win32Window {
 public:
  struct Point { unsigned int x; unsigned int y; };
  struct Size { unsigned int width; unsigned int height; };
  Win32Window();
  virtual ~Win32Window();
  static LRESULT CALLBACK WndProc(HWND const window, UINT const message,
                                  WPARAM const wparam, LPARAM const lparam) noexcept;
  bool Create(const std::wstring& title, const Point& origin, const Size& size);
  bool Show();
  void Destroy();
  HWND GetHandle() { return window_handle_; }
  void SetQuitOnClose(bool quit_on_close) { quit_on_close_ = quit_on_close; }
 protected:
  virtual bool OnCreate();
  virtual void OnDestroy();
  virtual LRESULT MessageHandler(HWND window, UINT const message,
                                 WPARAM const wparam, LPARAM const lparam) noexcept;
  virtual void OnActivate();
 private:
  friend class FlutterWindow;
  bool quit_on_close_ = false;
  HWND window_handle_ = nullptr;
  bool destroy_in_progress_ = false;
};
#endif
