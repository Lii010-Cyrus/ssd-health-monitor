# SSD Health

**A native macOS app for viewing cumulative SSD host I/O, controller-estimated endurance, and APFS space at a glance.**

![SSD Health window (device identifier and live readings redacted)](../screenshots/ssd-health-zh-Hant.png)

[繁體中文](../README.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

## Why this project exists

On **lower-memory M-series Macs, such as 8 GB M1 and 16 GB configurations**, demanding workloads—large projects, multitasking, virtual machines, or generative AI—can put pressure on unified memory. macOS compresses memory and may use swap space on the startup disk; sustained heavy swap workloads add disk I/O. This is workload-dependent: a smaller-memory Mac does not automatically experience heavy swapping, and cumulative SSD writes alone cannot identify swap as their source.

SSD Health makes the controller-reported total host reads and writes, vendor-estimated endurance use, and free space in the main APFS container easy to inspect. Counters cover the SSD's **lifetime across boots**, not just the current boot. The app does not measure or attribute macOS swap activity.

## Features

- NVMe SMART lifetime host reads and writes, power-on hours, available spare, and media errors.
- A clear Percentage Used gauge. This is a controller/vendor estimate, not a countdown or a precise remaining-years prediction.
- A proportional APFS breakdown of Data, macOS, other/management space, and shared free capacity.
- Five languages: Traditional Chinese, Simplified Chinese, English, Japanese, and Korean. Change languages from **SSD Health → Language**.
- Native SwiftUI/AppKit interface, system dark appearance, refresh button, and ⌘R shortcut.
- Local-only reads. No network access, telemetry, analytics, or report upload.

## Compatibility and limitations

- Universal 2 binary for Apple silicon (arm64) and Intel (x86_64); macOS 14 or later.
- SMART reporting depends on macOS exposing an internal NVMe device through its readable SMART interface. External drives are not supported, and SMART availability is not guaranteed for every SSD, adapter, or older Intel/T2 Mac.
- Storage breakdown comes from the APFS container summary supplied by `diskutil`; the app does not scan file contents.
- Cumulative host writes are not physical NAND writes and do not prove that swap caused the writes. Check **Activity Monitor → Memory** for memory pressure and Swap Used.
- The download is ad-hoc signed and has not been Developer ID signed or notarized. Gatekeeper may show a warning. A no-warning public release requires a Developer ID certificate and Apple notarization.

## Download and install

Download `SSD-Health-*-macOS-universal.dmg` from [Releases](https://github.com/Lii010-Cyrus/ssd-health-monitor/releases), open the image, and drag the app to **Applications**. Use the accompanying `.sha256` file to verify the download.

## Build from source

Requires Xcode with Swift 6 and the macOS 14 SDK:

```sh
bash build.sh
bash package.sh
```

The app and disk image are written to `.build/SSD Health.app` and `.build/release/`. The build compiles arm64 and x86_64 separately and combines them into a Universal 2 app.

## Data and methodology

Lifetime counters and Percentage Used come from the NVMe SMART/Health Information Log. The NVMe specification defines Percentage Used as a vendor estimate based on actual use and the manufacturer's prediction; it may exceed 100%. Read/write units represent 1,000 units of 512 bytes. The app reads these fields only; it does not format, repair, or write to the SSD.

References: [Apple Activity Monitor: View memory usage](https://support.apple.com/guide/activity-monitor/view-memory-usage-actmntr1004/mac) · [NVM Express Base Specification 2.0c](https://nvmexpress.org/wp-content/uploads/NVM-Express-Base-Specification-2.0c-2022.10.04-Ratified.pdf#page=196)

## Privacy

The project screenshot shows only the app window; the device identifier and live readings are redacted. At runtime, the app reads local IOKit NVMe SMART data and an APFS capacity summary. It does not connect to a network, collect, save, or transmit reports.
