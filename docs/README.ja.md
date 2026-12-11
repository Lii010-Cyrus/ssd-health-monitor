# SSD ヘルス

**SSD の累計ホスト読み書き量、コントローラ推定の耐久度、APFS 容量をひと目で確認できる macOS アプリです。**

![SSD ヘルスの画面（デバイス識別情報と実測値は伏せています）](../screenshots/ssd-health-zh-Hant.png)

[繁體中文](../README.md) · [简体中文](README.zh-Hans.md) · [English](README.en.md) · [한국어](README.ko.md)

## このプロジェクトについて

**8 GB の M1 や 16 GB 構成など、メモリの少ない M シリーズ Mac** では、大規模プロジェクト、マルチタスク、仮想マシン、生成 AI などの負荷によってユニファイドメモリに圧力がかかることがあります。macOS はメモリを圧縮し、起動ディスク上の Swap を使う場合があります。Swap が長時間多く使われる負荷ではディスク I/O も増えます。ただし、小容量メモリの Mac で必ず大量の Swap が発生するわけではなく、SSD の累計書き込み量だけから原因を特定することもできません。

本アプリでは SSD コントローラが報告する累計ホスト読み書き量、メーカー推定の耐久度使用率、メイン APFS コンテナの空き容量を確認できます。カウンタは **今回の起動だけでなく、使用開始から複数回の起動を通算した値**です。macOS の Swap 使用量を測定したり、書き込みの原因を特定したりはしません。

## 主な機能

- NVMe SMART の累計ホスト読み書き量、通電時間、予備領域、メディアエラーを表示。
- コントローラの Percentage Used を表示。寿命のカウントダウンや正確な残り年数ではなく、メーカー推定値です。
- APFS のデータ、macOS、その他／管理領域、共有空き容量を割合で表示。
- 繁体字中国語、簡体字中国語、英語、日本語、韓国語に対応。「SSD ヘルス → 言語」から切り替え。
- SwiftUI／AppKit のネイティブ画面、ダーク表示、更新ボタン、⌘R。
- データはローカルのみで読み取り、ネットワーク通信、テレメトリ、分析、レポート送信はありません。

## 対応環境と制限

- Apple silicon（arm64）と Intel（x86_64）の Universal 2 バイナリ。macOS 14 以降。
- SMART データは、macOS が内蔵 NVMe の SMART インターフェイスを公開している場合に取得できます。外付けドライブは対象外です。SSD、変換アダプタ、旧型 Intel／T2 Mac のすべてで取得できるとは限りません。
- 容量表示は `diskutil` が返す APFS コンテナ概要を使用し、ファイルの中身は走査しません。
- 累計ホスト書き込み量は NAND の物理書き込み量とは異なり、Swap が原因だとは証明できません。メモリ圧力と Swap Used は「アクティビティモニタ → メモリ」で確認してください。
- 配布イメージは ad hoc 署名で、Developer ID 署名と Apple 公証は未実施です。Gatekeeper の警告が表示される場合があります。警告のない公開配布には Developer ID 証明書と公証が必要です。

## ダウンロードとインストール

[Releases](https://github.com/Lii010-Cyrus/ssd-health-monitor/releases) から `SSD-Health-*-macOS-universal.dmg` をダウンロードして開き、アプリを「Applications」にドラッグします。ダウンロード検証用の `.sha256` も同梱します。

## ソースからビルド

Swift 6 と macOS 14 SDK を含む Xcode が必要です。

```sh
bash build.sh
bash package.sh
```

出力先は `.build/SSD Health.app` と `.build/release/` です。arm64 と x86_64 を個別にビルドして Universal 2 にまとめます。

## データと方法

累計カウンタと Percentage Used は NVMe SMART／Health Information Log から取得します。NVMe 規格では Percentage Used は実際の使用状況とメーカー予測に基づく推定値で、100% を超える場合もあります。読み書き単位は 512 バイト単位の 1,000 個分です。本アプリは読み取り専用で、SSD にフォーマット、修復、書き込み命令を送りません。

参考：[Apple「アクティビティモニタでメモリ使用状況を表示」](https://support.apple.com/ja-jp/guide/activity-monitor/view-memory-usage-actmntr1004/mac) · [NVM Express Base Specification 2.0c](https://nvmexpress.org/wp-content/uploads/NVM-Express-Base-Specification-2.0c-2022.10.04-Ratified.pdf#page=196)

## プライバシー

掲載画像ではアプリ画面だけを使い、デバイス識別情報と実測値を伏せています。実行時にローカルの IOKit NVMe SMART データと APFS 容量概要を読み取ります。ネットワーク接続、データ収集、保存、送信は行いません。
