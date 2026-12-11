# SSD 健康

**在一個原生 macOS 視窗中查看 SSD 累計主機讀寫量、控制器估算的剩餘耐久度，以及 APFS 空間分布。**

[簡體中文](docs/README.zh-Hans.md) · [English](docs/README.en.md) · [日本語](docs/README.ja.md) · [한국어](docs/README.ko.md)

![SSD 健康視窗（已遮蔽裝置識別與實際讀值）](screenshots/ssd-health-zh-Hant.png)

## 為什麼做這個工具

對 **8 GB M1、16 GB 等小記憶體的 M 系列 Mac**，在大型專案、多工、虛擬機或生成式 AI 工作負載下，統一記憶體可能出現較高壓力。macOS 會壓縮記憶體，並可能在啟動磁碟上使用 Swap；大量且持續的 Swap 工作負載也會增加磁碟讀寫。這不是每台小記憶體 Mac 都必然發生的情況，也不能只靠 SSD 累計寫入量判定寫入是由 Swap 造成。

「SSD 健康」讓你快速查看控制器回報的累計主機讀寫資料量、廠商估算的耐久度使用比例，以及主要 APFS 容器的可用空間。用量是 SSD **投入使用以來跨多次開機的總量**，不是單次開機的計數；程式目前不讀取或歸因 macOS Swap 統計。

## 功能

- 顯示 NVMe SMART 累計主機讀取、寫入、通電時數、備用空間與媒體錯誤。
- 以儀表呈現控制器回報的「Percentage Used」估計值；這是廠商估算，不是壽命倒數或精確剩餘年數。
- 以分布條顯示 APFS 資料卷宗、macOS 卷宗、其他／管理空間及共享可用容量。
- 支援繁體中文、簡體中文、英文、日文與韓文；可從「SSD 健康 → 語言」即時切換。
- 原生 SwiftUI／AppKit 介面、深色外觀、重新整理按鈕與 ⌘R 快捷鍵。
- 本機讀取，不上傳資料、不使用網路、不含分析或追蹤服務。

## 相容性與限制

- Universal 2：Apple Silicon（arm64）及 Intel（x86_64）。最低 macOS 14。
- SMART 健康數據須由 macOS 將內建 NVMe 裝置公開為可讀取的 SMART 裝置；不支援外接磁碟，也不保證每款 SSD、轉接器或舊款 Intel／T2 Mac 都會提供資料。找不到可讀裝置時，App 會顯示原因。
- 儲存空間分布使用 macOS `diskutil` 的 APFS 容器資料；不會掃描文件內容。
- 累計主機寫入量不是 NAND 快閃記憶體的物理寫入量，也無法單獨證明寫入來自 Swap。要觀察記憶體壓力與 Swap Used，請使用 macOS「活動監視器」的「記憶體」頁籤。
- 下載映像目前使用本機 ad hoc 簽章，尚未以 Developer ID 簽署及 Apple 公證。這可能觸發 macOS Gatekeeper 提示；公開下載的正式免提示發行需要開發者帳號簽章與公證。

## 下載與安裝

從 [Releases](https://github.com/Lii010-Cyrus/ssd-health-monitor/releases) 下載 `SSD-Health-*-macOS-universal.dmg`，打開映像後把 App 拖到「Applications」。旁邊的 `.sha256` 檔案用來核對下載完整性。

## 從原始碼建置

需要安裝含 Swift 6 的 Xcode 與 macOS 14 SDK：

```sh
bash build.sh
bash package.sh
```

產物位於 `.build/SSD Health.app` 與 `.build/release/`。建置會分別編譯 arm64 和 x86_64，再合成 Universal 2 App 與安裝用 DMG。

## 資料來源與方法

NVMe 累計讀寫量及 Percentage Used 來自控制器 SMART／Health Information Log；NVMe 規格將 Percentage Used 定義為依實際使用情形與製造商預估計算的生命週期比例，且允許超過 100%。讀寫資料單位為 1,000 個 512-byte 單位。App 只讀資料，不會下達格式化、修復或寫入 SSD 的命令。

參考：[Apple「在 Mac 上檢視記憶體使用情況」](https://support.apple.com/guide/activity-monitor/view-memory-usage-actmntr1004/mac) · [NVM Express Base Specification 2.0c，SMART／Health Information Log](https://nvmexpress.org/wp-content/uploads/NVM-Express-Base-Specification-2.0c-2022.10.04-Ratified.pdf#page=196)

## 隱私

螢幕截圖只呈現 App 介面；電腦型號與即時讀值已遮蔽。執行時，App 會在本機讀取 IOKit NVMe SMART 資料與 APFS 容量摘要。它不連線、不收集、不保存或傳送 SSD 報告。
