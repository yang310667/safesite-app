# SafeSite Mobile (`safesite-app`)

**SafeSite Mobile** 是智慧工地安全管理平台 [SafeSite](https://yang310667.github.io/safesite/) 的行動工作助手（Flutter Android / iOS），串接既有 Cloudflare Workers、D1 與 R2 API。

## 核心功能模組（4 個底部導覽分頁）

1. **法規快查**：串接既有 Cloudflare Workers AI 工安法規 RAG API，支援現行／2027 新制查詢、智慧標記、重要數值呈現與官方法規原文展開。
2. **照片紀錄**：相機拍照與多選相簿、旋轉與獨立標註衍生圖、長邊 ≤ 1920px / ≤ 5MB JPEG 壓縮與 EXIF 清除、本機持久化儲存與離線佇列同步至 Cloudflare R2/D1、改善前後對照。
3. **承攬商管理**：與 SafeSite Web 共享 Cloudflare D1 承攬商與派駐工區資料，支援搜尋、工區篩選、下拉重整、分頁，以及連動人員 Detail 與照片篩選。
4. **人員進場管理**：後端即時統計（今日進場、目前在場含跨午夜未離場、資格待確認）、`SAFESITE:v1:DEMO:<opaque_id>` QR Code 掃描與四級資格查核（綠／橘／紅／灰）、受控人工確認進出場（`X-Idempotency-Key` 防重複與 `Asia/Taipei` 伺服器時間）。

## 技術架構

- Flutter / Dart、Material 3
- GetX（狀態管理與路由）、Dio（HTTP Client）
- `mobile_scanner`、`image_picker`、`path_provider`、`shared_preferences`
- 後端：Cloudflare Workers + D1 + R2（不含任何硬編碼 API Key 或 Token）

## 本機開發與打包

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## 安全與 Demo 聲明

- 本專案目前為 Demo 階段，所有人員、承攬商與示意照片均為虛構資料。
- 程式碼與 APK 中不硬編碼任何 API Key、管理員 Token 或測試授權憑證；受控寫入操作須於執行期輸入限時測試憑證。
- Demo 資格檢核條件不等同法定資格認定，亦不連接真實工地門禁硬體。
