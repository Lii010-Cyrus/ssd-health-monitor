# SSD 상태

**SSD의 누적 호스트 읽기·쓰기, 컨트롤러가 추정한 내구도, APFS 저장 공간을 한눈에 확인하는 macOS 앱입니다.**

![SSD 상태 창(기기 식별 정보와 실제 수치는 가림 처리)](../screenshots/ssd-health-zh-Hant.png)

[繁體中文](../README.md) · [简体中文](README.zh-Hans.md) · [English](README.en.md) · [日本語](README.ja.md)

## 프로젝트 소개

**8GB M1, 16GB 구성 등 메모리가 적은 M 시리즈 Mac**에서는 대형 프로젝트, 멀티태스킹, 가상 머신, 생성형 AI 작업이 통합 메모리에 부담을 줄 수 있습니다. macOS는 메모리를 압축하고 시동 디스크의 Swap을 사용할 수 있으며, 지속적으로 많은 Swap을 사용하는 작업은 디스크 읽기·쓰기도 늘립니다. 메모리가 적다고 항상 대량 Swap이 발생하는 것은 아니며, SSD 누적 쓰기만으로 원인이 Swap이라고 단정할 수 없습니다.

SSD 상태는 컨트롤러가 보고하는 누적 호스트 읽기·쓰기, 제조사 추정 내구도 사용률, 기본 APFS 컨테이너의 여유 공간을 보여 줍니다. 카운터는 **이번 부팅 이후가 아니라 SSD 사용 시작부터 여러 번의 부팅을 통틀어 누적된 값**입니다. macOS Swap 사용량을 측정하거나 쓰기 원인을 분류하지는 않습니다.

## 기능

- NVMe SMART 누적 호스트 읽기·쓰기, 전원 켜짐 시간, 예비 공간, 미디어 오류 표시.
- 컨트롤러의 Percentage Used 추정값 표시. 수명 카운트다운이나 정확한 잔여 연수가 아닙니다.
- APFS 데이터, macOS, 기타/관리 공간, 공유 여유 공간을 비율로 시각화.
- 번체 중국어, 간체 중국어, 영어, 일본어, 한국어 지원. **SSD 상태 → 언어**에서 변경.
- SwiftUI/AppKit 네이티브 UI, 다크 모드, 새로 고침 버튼, ⌘R 단축키.
- 로컬 읽기만 수행하며 네트워크, 원격 전송, 분석 기능이 없습니다.

## 호환성 및 제한

- Apple silicon(arm64)과 Intel(x86_64)을 지원하는 Universal 2 바이너리, macOS 14 이상.
- SMART 상태는 macOS가 내장 NVMe의 읽기 가능한 SMART 인터페이스를 제공해야 표시됩니다. 외장 드라이브는 지원하지 않으며 모든 SSD, 어댑터, 구형 Intel/T2 Mac에서 데이터가 제공되는 것은 아닙니다.
- 저장 공간은 `diskutil`의 APFS 컨테이너 요약을 사용하며 파일 내용을 스캔하지 않습니다.
- 누적 호스트 쓰기는 NAND의 실제 물리 쓰기와 다르고 Swap이 원인임을 증명하지 않습니다. 메모리 압력과 Swap Used는 macOS ‘활성 상태 보기 → 메모리’에서 확인하세요.
- 배포 DMG는 ad hoc 서명만 되어 있고 Developer ID 서명 및 Apple 공증은 받지 않았습니다. Gatekeeper 경고가 표시될 수 있습니다. 경고 없는 공개 배포에는 개발자 인증서와 공증이 필요합니다.

## 다운로드 및 설치

[Releases](https://github.com/Lii010-Cyrus/ssd-health-monitor/releases)에서 `SSD-Health-*-macOS-universal.dmg`를 다운로드해 열고 앱을 ‘Applications’로 드래그하세요. 다운로드 무결성 확인용 `.sha256` 파일도 함께 제공합니다.

## 소스에서 빌드

Swift 6 및 macOS 14 SDK가 포함된 Xcode가 필요합니다.

```sh
bash build.sh
bash package.sh
```

결과물은 `.build/SSD Health.app` 및 `.build/release/`에 생성됩니다. arm64와 x86_64를 각각 빌드한 뒤 Universal 2 앱으로 합칩니다.

## 데이터 출처

누적 카운터와 Percentage Used는 NVMe SMART/Health Information Log에서 읽습니다. NVMe 규격에서 Percentage Used는 실제 사용과 제조사 예측에 기반한 수명 추정치이며 100%를 넘을 수 있습니다. 읽기·쓰기 단위는 512바이트 단위 1,000개입니다. 앱은 데이터를 읽기만 하며 SSD에 포맷, 복구, 쓰기 명령을 보내지 않습니다.

참고: [Apple 활성 상태 보기: 메모리 사용량 확인](https://support.apple.com/ko-kr/guide/activity-monitor/view-memory-usage-actmntr1004/mac) · [NVM Express Base Specification 2.0c](https://nvmexpress.org/wp-content/uploads/NVM-Express-Base-Specification-2.0c-2022.10.04-Ratified.pdf#page=196)

## 개인정보 보호

프로젝트 스크린샷은 앱 창만 보여 주며 기기 식별 정보와 실제 수치는 가렸습니다. 실행 중에는 로컬 IOKit NVMe SMART 데이터와 APFS 용량 요약만 읽습니다. 네트워크 통신, 수집, 저장, 전송은 없습니다.
