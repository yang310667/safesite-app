# SafeSite Mobile `v1.0.0-demo` Release Notes

- **發布版本**：`1.0.0+2`（Tag：`v1.0.0-demo`）
- **發布性質**：階段性 V1.0 Demo 展示版（採開發用簽署，**非正式商用發布版本**）
- **對應 Web 平台**：https://yang310667.github.io/safesite/
- **對應後端 Worker**：`https://safesite-regulation-worker.yanglo100379.workers.dev`
- **測試用 12 組 QR Code 頁面**：https://yang310667.github.io/safesite/demo-qr-test-sheet.html

---

## 附件與校驗資訊

- **Android APK 檔案**：`build/app/outputs/flutter-apk/app-release.apk`
- **檔案大小**：`78,137,002 bytes`（約 `78.1 MB` / `74.5 MiB`）
- **APK 簽署方式**：Android 開發用 Debug 金鑰（僅供 Demo 安裝測試，非正式 Play Store 簽署）
- **SHA-256 校驗碼**：
  ```text
  b96ab1be51884c647ed39ddcae6d3a6f4151917075fa6c32b2575383bc311765  app-release.apk
  ```
- **安全掃描**：已驗證原始碼、Git 歷史與建置完成之 APK 二進位檔內均**不含**任何 API Key、Cloudflare Token、R2 金鑰、管理員 Token 或真實個人資料。

---

## V1.0.0 Demo 功能摘要（Day 1～Day 5）

1. **AI 工安法規快查**
   - 真實串接既有 Cloudflare Workers RAG API，支援現行與 2027 新制查詢、智慧標記、重要數值呈現、官方法規原文預設收合、外部官方來源開啟與查詢重試。
   - Day 5 補齊查詢執行中之防重複點擊機制，避免連續點擊觸發多次 API 請求。
2. **工地照片紀錄與 R2／D1 同步**
   - 支援相機拍照、相簿多選、旋轉、獨立標註衍生圖、長邊 ≤ 1920px / ≤ 5 MB JPEG 壓縮與 EXIF 清除、本機持久化儲存、離線暫存與連線後補傳、改善前後照片比較。
   - Day 5 補齊已同步照片修改備註後之 `PATCH /api/photos/{id}` 雲端同步，確保 APP 與 Web 資料一致；修正 1.35x 系統放大字體於雙欄照片卡片之水平溢出問題。
3. **承攬商管理（與 Web 共享 D1）**
   - 支援公司名稱搜尋、工區篩選、下拉重整、分頁、7 區塊詳細資料、人員清單連動與照片篩選連動。
4. **人員進場管理與 QR Code 資格查核（與 Web 共享 D1）**
   - 後端即時計算今日不重複進場、目前在場（含跨午夜未離場）與資格待確認人數。
   - 支援 `SAFESITE:v1:DEMO:<opaque_id>` QR Code 掃描（防連掃、手電筒、權限處理、手動輸入、外部網址攔截）、四級色彩＋文字＋原因查核（綠／橘／紅／灰）、人工確認進出場（前後端雙重資格與授權驗證＋`X-Idempotency-Key`＋`Asia/Taipei` 伺服器時間）。

---

## 安裝與快速操作說明

1. **安裝 APK**：下載 `app-release.apk` 至 Android 手機並允許安裝來源即可安裝（桌面顯示名稱：`SafeSite`）。
2. **測試 AI 法規快查**：直接於首頁點擊常見問題或輸入工安問題（如「施工架工作臺寬度及踏板縫隙」）。
3. **測試 QR Code 掃描查核**：
   - 電腦瀏覽器開啟 https://yang310667.github.io/safesite/demo-qr-test-sheet.html
   - 手機開啟 SafeSite APP → 底部「人員進場」→ 點選「掃描 QR 查核」對準螢幕 QR Code 測試綠／橘／紅／灰四種情境。
4. **測試受控寫入（雲端照片上傳／人工進出場）**：
   - 點選「照片紀錄」或「人員進場」右上角鑰匙圖示，輸入管理員提供之執行期限時測試 Token；無 Token 時系統僅允許唯讀查詢與本機照片保存。

---

## 已知限制（V1.0 Demo 階段）

- 所有承攬商、人員、證照、進出場與示意照片皆為虛構 Demo 資料；Demo 資格判定不等同法定資格，且不連接實體門禁硬體。
- 尚未於實體 Android／iOS 手機進行人工實機相機掃碼與拍照驗收（本階段已完成自動化測試、線上 Worker E2E、Android Release APK 打包及 iOS Simulator 編譯啟動驗證）。
- 尚未導入正式帳號登入、多角色 RBAC 及正式商店簽署憑證（Android Release Keystore / Apple Developer Program）。
