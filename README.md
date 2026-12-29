# SafeSite Mobile (`safesite-app`) — V1.0.0 Demo

**SafeSite Mobile** 是智慧工地安全管理平台 [SafeSite Web](https://yang310667.github.io/safesite/) 的行動工作助手（Flutter Android / iOS），定位為工地現場人員的快速查詢與查核工具，共用既有 Cloudflare Workers、D1 與 R2 後端 API。

- **目前版本**：`v1.0.0+2`（Tag：`v1.0.0-demo`）
- **SafeSite Web 平台**：https://yang310667.github.io/safesite/
- **12 組示範人員 QR Code 掃描測試頁**：https://yang310667.github.io/safesite/demo-qr-test-sheet.html

---

## 一、核心功能介紹（4 個主要分頁）

1. **法規快查（預設首頁）**
   - 直接串接既有 Cloudflare Workers AI 工安法規 RAG API（與 Web 共用同一後端，不另建模型或重覆呼叫 LLM）。
   - 支援自然語言查詢、常見現場快查、現行／2027 新制／指定日期查詢、智慧標記、直接答案與重要數值置頂、官方法規原文預設收合、官方來源外開連結、查詢失敗重試與防重複點擊機制。
2. **照片紀錄**
   - 支援相機拍照、多張相簿選擇、旋轉、獨立標註衍生圖（保留原始影像不覆蓋）。
   - 上傳前自動壓縮為長邊 ≤ 1920px、≤ 5 MB JPEG 並移除 EXIF 定位與個人資訊。
   - 本機持久化儲存（重開 APP 保留紀錄），離線可先建立草稿，連線且輸入執行期授權憑證後同步至 Cloudflare R2（非公開隔離 Demo Bucket）與 D1，並支援備註修改 `PATCH` 同步與改善前後比較。
3. **承攬商管理**
   - 串接 Cloudflare D1 真實 API，與 SafeSite Web 共享同一份承攬商與派駐工區資料。
   - 支援公司名稱搜尋、工區篩選、下拉重新整理、分頁、7 區塊 Detail 頁面（可點擊所屬人員直達人員 Detail，並可點擊相關照片直接帶入承攬商條件至「照片紀錄」）。
4. **人員進場管理與 QR Code 查核**
   - 總覽呈現 3 項後端即時統計數字（今日不重複進場、目前在場含跨午夜未離場、資格待確認）。
   - 內建 `mobile_scanner` QR Code 掃描器（手電筒開關、權限處理、掃描後自動暫停相機、前後景資源釋放、手動輸入人員編號），僅接受版本化格式 `SAFESITE:v1:DEMO:<opaque_id>`，嚴格攔截外部網址。
   - 資格查核頁以**四級燈號＋文字＋明確原因**（綠／橘／紅／灰）呈現，掃描絕不自動進場，須由操作者人工確認並經後端二次驗證資格、授權與 `X-Idempotency-Key`（使用伺服器 `Asia/Taipei` 時間）。

---

## 二、操作截圖

![SafeSite Mobile V1.0 Demo — iOS Simulator 畫面](docs/screenshots/ios_v1_demo_home.png)

---

## 三、Android 安裝與操作方式

1. 取得 Release APK（或自行建置 `flutter build apk --release`）：
   - 檔案：`build/app/outputs/flutter-apk/app-release.apk`
   - 建議先以 SHA-256 校驗碼比對檔案完整性（見 [RELEASE_NOTES_v1.0.0-demo.md](RELEASE_NOTES_v1.0.0-demo.md)）。
2. 將 APK 傳至 Android 手機，開啟「允許安裝未知來源應用程式」後安裝（APP 顯示名稱為 **SafeSite**）。
3. **唯讀功能**（法規快查、照片本機紀錄、承攬商與人員資格查閱、QR 掃描查核）安裝後即可直接使用。
4. **受控 Demo 雲端寫入**（照片雲端 R2 上傳、人工確認示範進場／離場）：點選「照片紀錄」或「人員進場」右上角鑰匙圖示，輸入管理員提供之執行期限時測試 Token 後即可操作（憑證僅暫存記憶體，關閉 APP 即清除）。

---

## 四、iOS 本地測試方式

```bash
flutter pub get
cd ios && pod install && cd ..
flutter run -d "iPhone 17 Pro"
```

若本機 Xcode 版本遇 Simulator 架構順序檢查問題，可使用以下指令編譯 iOS Simulator：

```bash
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Debug -sdk iphonesimulator \
  ONLY_ACTIVE_ARCH=YES ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build
```

> iOS 實機安裝需於 Xcode 選擇個人或團隊 Apple Developer 簽署憑證；目前 Demo 階段不強制產出可公開分發之 IPA 或上架 TestFlight / App Store。

---

## 五、Demo 資料及已知限制

- **虛構示範資料**：所有承攬商（6 家）、施工人員（100 人）、教育訓練與證照、進出場紀錄（229 筆）及內建 12 張示意照片皆為虛構 Demo 資料，不含任何真實個人敏感資訊（無身分證字號、無私人手機號碼、無證照影像）。
- **非正式門禁／非法律資格認定**：QR Code 僅用於識別人員，Demo 資格檢核條件（`DEMO-INTERNAL-v1.0`）不等同國家法定標準，不得據此認定人員可實際進場施工，亦未連接實體門禁硬體。
- **Android Debug/Demo 簽署**：目前 `v1.0.0-demo` APK 採用開發用簽署金鑰（`debug` signing config），僅供 Demo 展示與內部測試，非正式商用發布版本。
- **授權模式**：本階段尚未導入正式帳號登入與多角色 RBAC；所有寫入 API 皆由後端驗證受控 Demo Token，匿名請求一律拒絕（HTTP `401`）。
