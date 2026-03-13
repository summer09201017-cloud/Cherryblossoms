# Sakura Cursor Trail (PC + Mobile)

同一份網頁同時支援：
1. PC 滑鼠移動
2. 手機手指滑動

## 部署（GitHub Pages）
1. 建立一個 GitHub repo（建議 Public）。
2. 上傳 `index.html`、`manifest.webmanifest`、`sw.js`、`icons/`。
3. 到 `Settings -> Pages`。
4. `Source` 選 `Deploy from a branch`。
5. `Branch` 選 `main`，資料夾選 `/ (root)`。
6. 儲存後等待 1-3 分鐘，拿到公開網址。
7. 把網址分享給手機使用者即可。

## 手機桌面安裝（PWA）
### iPhone（Safari）
1. 開啟你的網址。
2. 按分享按鈕。
3. 選 `加入主畫面`。
4. 從主畫面啟動後會以近似 App 的全螢幕模式執行。

### Android（Chrome）
1. 開啟你的網址。
2. 選單中點 `Add to Home screen` / `安裝應用程式`。
3. 從主畫面啟動即可。

## LINE 使用方式
1. 把網站網址貼到 LINE。
2. 在 LINE 內建瀏覽器開啟，也可以運作櫻花效果。

## 重要限制（你問的「超過瀏覽器」）
1. 純網頁（含 PWA）無法在手機系統層做全域浮層特效。
2. 不能覆蓋其他 App 的畫面，也不能直接套在 LINE 聊天介面上。
3. 若要「跨所有 App 都有特效」，必須做原生 App：
4. Android 可研究浮層權限，但限制很多。
5. iOS 基本上不允許這類全域浮層效果。
