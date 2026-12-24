# RunCat Neo

## Stormbreaker fork

RunCat Neo ที่เพิ่มขวาน Stormbreaker ซึ่งเปลี่ยนตามการทำงานของ CPU อยู่ใน branch `feature/stormbreaker-cpu`

### ติดตั้ง

ต้องใช้ macOS 26 ขึ้นไป และ Xcode 27.2 ขึ้นไป

1. เปิด Terminal แล้วรัน

   ```bash
   git clone -b feature/stormbreaker-cpu https://github.com/Thanadol44/RunCatNeo.git
   open RunCatNeo/RunCatNeo.xcodeproj
   ```

2. รอ Xcode โหลด package ให้เสร็จ ถ้าถามเรื่อง plugin **LicenseList** ให้กด **Trust & Enable**
3. เลือก scheme **RunCatNeo** และ **My Mac** แล้วกด Run (Cmd+R) ไม่ต้องมี development team
4. ไอคอนขวานจะอยู่บน menu bar และมีหน้าต่างอธิบายสั้น ๆ ในครั้งแรก

ถ้าจะใช้โดยไม่ต้องเปิด Xcode ให้กด **Product → Show Build Folder in Finder** แล้วลาก **RunCat Stormbreaker** จาก `Products/Debug` ไปไว้ใน Applications

### ใช้งาน

กดไอคอนขวาน แล้วเปิดเมนู ☰

| เมนู | ความหมาย | ค่าเริ่มต้น |
|---|---|---|
| Runner | ภาพช่วงปกติ | Stormbreaker Blue |
| Runner Under Heavy Load | ภาพช่วงโหลดหนัก หรือ Same as Runner ถ้าไม่อยากให้สลับ | Stormbreaker Gold |
| Heavy Load Threshold | CPU ที่นับว่าโหลดหนัก (30–95%) | 95% |
| Split Custom Runner Frames by CPU Level | แบ่งเฟรมของ custom runner ตามระดับ CPU | ปิด |
| Check Official Updates | ดูว่า RunCat Neo ต้นทางมีของใหม่หรือไม่ (ไม่อัปเดตเอง) | |

**ระดับของ Stormbreaker Blue:** 0–19%, 20–39%, 40–59%, 60–79% และ 80% ขึ้นไป

**การสลับเป็นโหลดหนัก:** ต้องถึงเกณฑ์ 2 ครั้งติด และกลับเมื่อต่ำกว่าเกณฑ์เกิน 5% 2 ครั้งติด ถ้าตั้งเกณฑ์ต่ำ จะเห็นระดับฟ้าไม่ครบ

ความเร็วของภาพเปลี่ยนตาม CPU ด้วย

### ใช้ runner ของตัวเองให้ไล่ระดับ

1. สร้าง custom runner ในหน้าตั้งค่า เรียงเฟรมจากระดับต่ำไปสูง (สูงสุด 30 เฟรม)
2. เลือกตัวนั้นในช่อง **Runner**
3. ตั้ง **Runner Under Heavy Load** เป็น **Same as Runner**
4. ติ๊ก **Split Custom Runner Frames by CPU Level**

แอปแบ่งเฟรมเป็น 5 ช่วงใกล้เคียงกัน เช่น 30 เฟรม ได้ระดับละ 6 เฟรม แนะนำอย่างน้อย 20 เฟรม ถ้าน้อยกว่า 5 เฟรมจะไม่แบ่ง

### ใช้ runner จาก Runner Gallery ทางการ

1. เปิด [Runner Gallery](https://runcat-dev.github.io/RunnerGallery/) แล้วดาวน์โหลดไฟล์ ZIP ของ runner ที่ต้องการ
2. ในหน้าตั้งค่า runner ของแอป กด **Import from ZIP**
3. เลือกใช้ได้เหมือน custom runner ทั่วไป ถ้าติ๊ก **Split Custom Runner Frames by CPU Level** แอปจะแบ่งเฟรมตามระดับ CPU

ภาพส่วนมากใน gallery เป็นลูปท่าเดียว ไม่ได้เรียงจากเบาไปหนัก การแบ่งระดับจึงอาจเห็นเป็นคนละช่วงของท่าเท่านั้น

Runner Gallery ใช้สัญญาอนุญาต [Apache-2.0](https://github.com/runcat-dev/RunnerGallery/blob/main/LICENSE) ถ้าจะนำไฟล์ภาพไปแจกต่อหรือใส่ใน repo ต้องทำตามเงื่อนไข เช่น แนบสัญญาอนุญาตและคงเครดิตไว้

### สำหรับคนแก้โค้ด

- `RunCatNeo/Stormbreaker.plist` ภาพทุกเฟรม (key `blue1`–`blue5` และ `gold`)
- `LocalPackage/Sources/DataSource/Entities/Metrics/CPULoad.swift` เกณฑ์ CPU
- `LocalPackage/Sources/Model/Services/RunnerService.swift` สลับและแบ่งเฟรมตามโหลด
- `LocalPackage/Sources/Model/Services/StormbreakerFrames.swift` โหลดภาพจาก plist
- เมื่อรวม `upstream/main` แล้ว ต้องเปลี่ยน `mergedCommit` ใน `LocalPackage/Sources/DataSource/Entities/OfficialRepository.swift` เป็นผลของ `git rev-parse upstream/main`

---

**A cute running cat animation on your macOS menubar.**

> [!CAUTION]
>
> - This project is for macOS, so we do not accept inquiries about Windows version.
> - We do not accept issues or pull requests in languages other than English.
> - Issues that do not follow the Issue Template will be closed without question.
> - Requests to add new runners are not accepted here. Please make them in the [Runner Gallery](https://runcat-dev.github.io/RunnerGallery/).

[![Issues](https://img.shields.io/github/issues/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/issues)
[![Forks](https://img.shields.io/github/forks/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/network/members)
[![Stars](https://img.shields.io/github/stars/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/stargazers)
[![Top language](https://img.shields.io/github/languages/top/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/)
[![Releases](https://img.shields.io/github/v/release/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/releases)
[![License](https://img.shields.io/github/license/runcat-dev/RunCatNeo)](https://github.com/runcat-dev/RunCatNeo/)

`Swift` `macOS` `Xcode` `RunCat`

<img src="./docs/images/en/demo.gif" width="449" height="350" alt="demo" />

## Installation

RunCat Neo is available for installation on the App Store or via [Homebrew](https://brew.sh).

- Requirement: macOS 26 or higher
- App Store: https://apps.apple.com/us/app/runcat-neo/id6757801838
- Homebrew: `brew install --cask runcat-neo`
- Language:
  - Chinese (simplified)
  - Chinese (traditional)
  - English (primary)
  - French
  - German
  - Japanese
  - Korean
  - Russian
  - Spanish
  - Vietnamese

## Development

- Xcode 27.2+
- Swift 6.2

## Architecture

This project is built using an architecture called [LUCA](https://kyome22.github.io/LUCA/).

## Custom Metrics

RunCat can watch any local JSON file in the documented format and render it as a card on the dashboard. Use it to display Claude Code usage, GPU temperature, GitHub contributions, remaining reminders, or anything else you can write to a file.

The samples below are references for building your own Custom Metrics. Give the JSON schema and a sample to your AI assistant, then describe what you want to display. You can also use the samples as they are.

- [JSON schema](docs/CustomMetricsSchema.md)
- [Claude Code statusLine sample](docs/samples/claude-code/)
- [Codex integration sample](docs/samples/codex/)
- [GPU sample](docs/samples/gpu/)
- [Weather sample](docs/samples/weather/)

## Custom Runners

By creating your own keyframe animations, you can have any runner you like dashing across your menu bar. You can also find resources for custom runners showcased and distributed in the [Runner Gallery](https://runcat-dev.github.io/RunnerGallery/).

Runners are managed in the Runner Gallery, not in this repository. If you want a new runner added, or want to share one you made, please head to the [Runner Gallery](https://runcat-dev.github.io/RunnerGallery/) instead of opening an Issue here.

## RunCat Developers' Community

This is a space for RunCat contributors to communicate closely regarding development and operations.
We welcome anyone interested in contributing to RunCat.
However, please note that this is a place for discussing features, not for submitting requests.
For requests, please create an Issue according to the template.

Portal: https://runcat-dev.github.io

## Contributors

<a href="https://github.com/runcat-dev/RunCatNeo/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=runcat-dev/RunCatNeo" />
</a>
