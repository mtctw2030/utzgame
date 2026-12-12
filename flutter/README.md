# 五子棋 Flutter 專案

純 Flutter 原生繪製版（不用 WebView）：15 路棋盤 CustomPaint、人機對戰／雙人對戰、
五連勝負判定、悔棋、重開、活三／死四／活四提示、落子音效與震動。
套件名稱 `com.utzgame.gomoku`，無第三方套件依賴，完全離線、不收集資料。

## 專案結構

```
flutter_專案/
├── pubspec.yaml                 專案設定（name: utz_gomoku）
├── analysis_options.yaml
├── lib/main.dart                遊戲全部邏輯（繁體中文註釋）
├── test/widget_test.dart        基本元件測試
└── android/                     Android 平台設定
    ├── settings.gradle / build.gradle / gradle.properties
    └── app/
        ├── build.gradle         applicationId com.utzgame.gomoku
        └── src/main/
            ├── AndroidManifest.xml（無 INTERNET 權限）
            ├── kotlin/com/utzgame/gomoku/MainActivity.kt
            └── res/（圖示、啟動主題）
```

## 未編譯驗證（重要）

本專案建立時，建置環境沒有 Flutter SDK，因此**尚未實際編譯或執行驗證**。
`lib/main.dart` 已用 Dart SDK 的 `dart format` 做語法解析檢查（見下方紀錄），
但 Flutter 元件 API 是否與你安裝的 Flutter 版本完全相容，仍需本機驗證。

## 使用步驟

1. 安裝 Flutter SDK（stable 版）並執行 `flutter doctor`，確認 Android toolchain 正常。
2. 進入本資料夾，補齊平台檔案（Gradle Wrapper、iOS 專案等本專案未附的部分）：

   ```bash
   cd flutter_專案
   flutter create --project-name utz_gomoku --org com.utzgame .
   ```

   注意：`flutter create .` 會補上缺少的檔案；若它覆寫了
   `android/app/src/main/AndroidManifest.xml` 或 `lib/main.dart`，
   請還原成本專案版本（特別是移除預設的 INTERNET 權限）。
3. 取得套件並執行：

   ```bash
   flutter pub get
   flutter test
   flutter run
   ```
4. 出 Google Play 正式包：

   ```bash
   flutter build appbundle --release
   ```

   簽章：建立 `android/key.properties` 指向既有 release keystore
   （在 Samsung 資料夾 `04_簽章金鑰_勿上傳/`），並在
   `android/app/build.gradle` 的 release 設定引用；密碼不要寫進版控檔案。
   目前 build.gradle 的 release 先用 debug 簽章，僅供本機測試。
5. targetSdk：Flutter 版 `flutter.targetSdkVersion` 隨 Flutter 版本而定，
   上架前確認符合 Google Play 當時要求（2026-08-31 起 target API 36），
   不足時在 `android/app/build.gradle` 明確指定 `targetSdk = 36`，
   並確認所用 Flutter 版本支援 16KB page size。

## 與現行版的差異

- 現行 Java/Kotlin 版：WebView 載入 `index.html`，功能最完整（音效合成、三種難度等）。
- Flutter 版：原生繪製，AI 為簡單評分法（會擋活三／死四、優先自己連五），
  音效用系統點擊聲；好處是一份程式碼之後可共用到 iOS。
- 兩版套件名稱相同，擇一上傳，不要混用 versionCode。

## 驗證紀錄

- 2026-12-11：用 Dart SDK 3.5.4 對 `lib/main.dart` 與 `test/widget_test.dart`
  執行 `dart format --output=none`，語法解析通過（exit 0）。
  `dart analyze` 因無 Flutter SDK，`package:flutter/...` 無法解析而報錯，
  屬預期結果，不代表程式邏輯錯誤。
  Flutter 編譯／執行未驗證，需在安裝 Flutter 的機器上完成。

## Windows / Microsoft Store 版補充

- windows/ 為手工整理的官方模板參考版，正式編譯前先執行 `flutter create --platforms=windows .` 產生官方完整版覆蓋
- MSIX 設定在 pubspec.yaml 的 msix_config；identity_name 與 publisher_display_name 必須從 Partner Center 保留名稱後複製真實值
- 無 Windows 電腦時，用 .github/workflows/build-windows-msix.yml 在 GitHub Actions 雲端 Windows 編譯打包
- 詳細步驟見上層 README.md 與 MicrosoftStore_上架資料.md
