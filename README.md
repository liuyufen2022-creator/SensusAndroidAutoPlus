# Android Auto+

> **中文说明在前，English follows below.**
>
> **这是原项目 [aaayd/SensusAndroidAutoPlus](https://github.com/aaayd/SensusAndroidAutoPlus) 的一个 fork。** 原项目提供 Volvo Sensus 车机上的 Android Auto；本 fork 增加了百度 CarLife+ 和小米 CarWith（CarLife 插件）的兼容支持，面向中国大陆使用场景。手机或使用环境不支持 Android Auto 时，可尝试选择 CarLife 手机互联模式。Android Auto 原有功能保持不变。

Android Auto+ 可在 Volvo Sensus IHU 3.2 车机上运行，支持 Android Auto 有线或 Wi-Fi 连接。选择 **CarLife** 手机互联后，还可以连接运行百度 CarLife+ 或小米 CarWith CarLife 插件的手机，支持画面显示、触控、音乐和语音导航；v3.6.3 起支持**手机热点、WLAN（同一路由器）和 USB 数据线**三种连法。车机界面与文档已**全面汉化**（简体中文）。它是独立应用，不会修改车辆系统。

> [!CAUTION]
> **安装非官方软件可能导致车机永久损坏。** 软件按“现状”提供，不提供任何保证；安装和使用风险由你自行承担，作者不对可能造成的损坏负责。
>
> 本项目面向 **Sensus IHU 3.2**。请先阅读[关于 IHU 3.0 和 3.1 的说明](docs/DETAILS.md#ihu-30-与-31)。应用可以访问车机的全部内容，请只安装你信任的软件。

> [!IMPORTANT]
> **本项目与 Volvo 或 Google 均无关联。** 仓库不包含 Volvo 固件。“Android Auto”是 Google 的商标。

## 功能（最新版本 v3.6.5）

- **Android Auto：** 保持原项目的有线和 Wi-Fi 使用方式。
- **本版本合并上游 beta 3.8.30–3.8.34（v3.6.5）**：音源接续（source_ours——手机播放中关车、下次以本应用为源启动时不再追问声音归属）、地图卡片三档（关/应用/本应用）、语音按钮轮询优化（无手机时 50ms）、probe 超时修复、"Phone link" 选择移至首页；本线全部优化（中文界面、CarLife 有线/WLAN 路径、语言行）原样保留。
- **界面语言**：默认简体中文（`lang/zh-Hans.txt`）；可在 `settings.txt` 的 `language`、Homebrew 语言或车机上报语言里改（另含 `lang/zh-Hant.txt`、`pl.txt`、`lt.txt`）；英文内置。
- **CarLife 手机互联（独立适配的 CarLife+ 协议）：** 在应用首页 *How to connect*（连接方法）下把手机互联选为 **CarLife**（或在 `settings.txt` 里设 `carlife = 1`），即可连接百度 CarLife+，或小米 CarWith / OPPO Car+ / vivo Jovi InCar / 荣耀车联中的 CarLife 通道。CarLife 与 Android Auto 是两套不同的协议，本 fork 在原有 Android Auto 协议栈之外**单独适配了 CarLife+ 车机端协议**（握手、RSA/AES 加密、H.264 视频、PCM 音频、触控），Android Auto 原有功能保持不变。
- **CarLife 的三种连法（v3.6.3）：**
  1. **手机热点**：手机开热点并停留在 CarLife/CarWith 的无线连接等待页面，让车机连上该热点，然后打开 Android Auto+。
  2. **WLAN（同一路由器）**：车机和手机连同一个 Wi-Fi 网络（同一路由器），其余相同。
  3. **USB 数据线（v3.6.3 新增）**：手机插上车机 USB 数据口即可，无需热点；车机会把手机切入配件模式并在数据线上运行 CarLife+ 协议。手机上 CarLife/CarWith 需选择有线连接。若手机在数据线上应答的不是 CarLife，页面会给出提示（可改用 Wi-Fi，或设 `carlife_cable = 0` 强制无线）。
- **界面全面汉化（v3.6.3）：** 车机屏幕上的所有文字（连接步骤、设置页、提示信息、仪表盘转向词）均为简体中文；日志保持英文便于诊断。详见[更新说明](docs/CHANGELOG.md)。
- **实车验证环境：** **三星手机 + Volvo XC90 T8（2022 款）**、IHU 3.2。**2027-01-01 实车记录**（见[更新说明](docs/CHANGELOG.md)）：无线热点与 WLAN 连接通过、设置页与汉化确认；**有线 USB 数据线**定位为手机进配件模式后 bulk 双向沉默——车机自带 AA 应用走同一条驱动路同样沉默，车机应用层已排除，换件定位（手机/线/口）进行中；其他手机品牌/型号、车机年款、IHU 版本及 App 版本的组合未做完整验证，**不保证一定可用**。
- **官方百度 CarLife+（三星等手机）适配（v3.6.3）：** 官方 CarLife+ App 与小米 CarWith 的 CarLife 通道在车机端有三处不同，均已修复：
  1. **发现**：车机现在监听手机每 2 秒发往 UDP 7999 的 beacon，并向 UDP 8999 发送含 "carlifehost" 的查询（百度官方车机库 WifiConnectManager 即靠 7999 取得手机 IP）；车机同时在自己的 7 通道端口组上监听"手机反连车机"（MD-Lib 模式）；/24 网段扫描修复了字节序错误（此前扫的是错误的一个八位组），并新增扫描车机自身所在网段——三星热点的网段通常不在 192.168.43/44/45.x 之列，这正是"一直找不到手机"的最可能原因。仍找不到时可在 `AAProdigy/settings.txt` 里用 `phone_address` 直接写手机 IP。
  2. **握手顺序**：官方 CarLife+ 要求 0x18003 设备信息先于 0x18048 授权应答发出（carone 实测记录），否则 0x1004b 授权被拒；现在设备信息在收到 0x10004 后即先发。
  3. **nonce 格式**：官方 CarLife+ 要求时间串 `2.0;yyyy-MM-dd-HH-mm-ss`，CarWith/Car+ 要求 32 位 hex。现在默认 hex 起步，被拒后自动换时间串重试，并记住通过的那种格式（`carlife_nonce = 1` 仍可强制时间串）。
- **9 英寸竖屏车机：** 应用会向手机请求 **768×1024** 竖屏画面。手机应用是否能按竖屏布局显示取决于手机端；CarWith 有竖屏选项，百度 CarLife+ 目前不支持。
- **仪表盘显示限制：** CarLife 只有一路视频流，机制与 CarPlay / Android Auto 不同，因此驾驶员显示屏中间位置目前**无法显示地图或转向提示卡**，只能显示歌曲名称和歌手。除非全盘重写视频/仪表管线，否则暂时无法解决。

更多设置、日志、证书、CarLife 三种连法的实现细节及自行构建说明见[详细文档](docs/DETAILS.md)。历次变更见[更新说明](docs/CHANGELOG.md)。CarLife/CarWith 研究记录见[协议调研](docs/XIAOMI_PROJECTION_RESEARCH.md)。

## 安装

**方法一：Homebrew 在线安装（推荐）。** 本仓库根目录带有 Homebrew（[SPAppstore](https://github.com/aaayd/SPAppstore)）索引 `spappstore.json` 及 `packages/` 中的安装包（v3.6.5，可回退到 v3.6.4 / v3.6.3）。在车机 Homebrew 中打开 **Repositories → Add repository**，输入 `liuyufen2022-creator/SensusAndroidAutoPlus` 并刷新，然后在 **Apps** 中选择 **Android Auto+** 安装或更新。车机需能访问 raw.githubusercontent.com；如不能，可将本仓库镜像到自有 HTTPS 主机后填写完整索引地址。

**方法二：U 盘安装。**

1. 从[最新版本 v3.6.5](https://github.com/liuyufen2022-creator/SensusAndroidAutoPlus/releases/tag/v3.6.5)下载 `SensusAndroidAutoPlus_v3.6.5.vbf`（[直接下载](https://github.com/liuyufen2022-creator/SensusAndroidAutoPlus/releases/download/v3.6.5/SensusAndroidAutoPlus_v3.6.5.vbf)）。
2. 将 `.vbf` 放在 USB 随身碟的文件夹中，例如 `AAProdigy/`。**不要将 `.vbf` 放在 USB 根目录**：车辆自带的软件更新可能会将它误判为 Gracenote 更新，导致应用图标未安装。
3. 在车机 Homebrew 中选择 **Repositories → Install from USB**，并按提示安装。

此安装会替换现有的 Android Auto+（使用相同的应用 ID）。本版本的 `sw_version` 为 **DT**（v3.6.4 为 **DS**，v3.6.3 为 **DR**）。

感谢 **Joker** 提供 IHU 3.0/3.1 实现，并为驾驶员显示屏（DIM）带来地图显示。

## 致谢与许可

- [OpenAuto Prodigy](https://github.com/mrmees/openauto-prodigy) 和 [open-android-auto](https://github.com/mrmees/open-android-auto)，由 mrmees 开发；本应用基于其工作并复用了车机证书
- [aasdk](https://github.com/opencardev/aasdk) 和 [openauto](https://github.com/opencardev/openauto)，由 opencardev 开发
- [OpenIHU](https://github.com/x119/OpenIHU)（X119）和 [sensus-sdk](https://github.com/sls13n/sensus-sdk)（sls13n）
- [FFmpeg](https://ffmpeg.org)、[BearSSL](https://bearssl.org) 和 Google [Material Symbols](https://github.com/google/material-design-icons)
- CarLife 协议参考：[carone](https://github.com/taksssss/carone)（taksssss）和 [QPlay](https://github.com/deku772/QPlay)（deku772）

完整第三方组件与许可证见 [THIRD-PARTY.md](THIRD-PARTY.md)。Android Auto+ 使用 [GPL 3.0](LICENSE) 许可。

---

# Android Auto+ (English)

> **This project is a fork of the original [aaayd/SensusAndroidAutoPlus](https://github.com/aaayd/SensusAndroidAutoPlus).** The original project brings Android Auto to Volvo Sensus head units. This fork adds compatibility with Baidu CarLife+ and Xiaomi CarWith (through its CarLife plugin), with users in mainland China in mind. If Android Auto is unavailable on your phone or in your use case, try the CarLife phone-link mode. The existing Android Auto behavior is unchanged.

Android Auto+ runs on Volvo Sensus IHU 3.2 head units and supports Android Auto by cable or Wi-Fi. With **CarLife** selected as the phone link, it can also connect to a phone running Baidu CarLife+ or the CarLife plugin in Xiaomi CarWith, with video, touch, music and spoken directions; since v3.6.3 over the phone's hotspot, over WLAN (the same router), or over the USB cable. The on-screen texts and the documentation are in Simplified Chinese. It is a standalone app and does not modify the car's system.

> [!CAUTION]
> **Installing unofficial software can permanently damage your head unit.** This software is provided as is, with no warranty. You use it entirely at your own risk, and the authors accept no responsibility for any damage.
>
> This project targets **Sensus IHU 3.2**. Read [About the IHU 3.0 and 3.1](docs/DETAILS.md#ihu-30-与-31) first. Apps have full access to the head unit; only install software from people you trust.

> [!IMPORTANT]
> **This project is not affiliated with Volvo or Google.** No Volvo firmware is included. “Android Auto” is a trademark of Google.

## Features (latest release: v3.6.5)

- **Android Auto:** The original wired and Wi-Fi behavior remains unchanged.
- **CarLife phone link (separate CarLife+ protocol adaptation):** On the app's first page, under **How to connect**, choose **CarLife** (or set `carlife = 1` in settings.txt) to connect to Baidu CarLife+ or the CarLife channel in Xiaomi CarWith, OPPO Car+, vivo Jovi InCar or Honor Auto. CarLife and Android Auto are two different protocols; on top of the existing Android Auto stack this fork **separately implements the CarLife+ head-unit protocol** (handshake, RSA/AES encryption, H.264 video, PCM audio, touch). The existing Android Auto behavior is unchanged.
- **Three ways to connect (v3.6.3):**
  1. **Phone hotspot:** open CarLife+ (or the CarLife plugin in CarWith) on the phone and leave it waiting for the car, with the hotspot enabled; let the car join that hotspot, then open Android Auto+.
  2. **WLAN (the same router):** put the car and the phone on the same Wi-Fi network; the rest is the same.
  3. **USB cable (new in v3.6.3):** plug the phone into the car's USB data port; the unit puts it into accessory mode and runs CarLife+ over the cable, no hotspot needed. Choose the wired connection in CarLife/CarWith on the phone. If the phone does not answer with CarLife on the cable, the page says so — use Wi-Fi instead, or set `carlife_cable = 0` to stay wireless.
- **The screens are in Simplified Chinese (v3.6.3):** every on-screen text (connection steps, settings, messages, the driver display's turn words); the log stays in English for diagnosis. See the [changelog](docs/CHANGELOG.md).
- **This version merges upstream beta 3.8.30–3.8.34 (v3.6.5):** the source goes on (source_ours — a car shut off while the phone plays starts with this app as its source and is not asked again about the sound), the map card in three steps (off / the app's / ours), the voice button polls at 50 ms without a phone, the probe timeout fix, and the Phone link choice moved to the first page; every optimisation of the other line (Chinese screens, the CarLife cable and WLAN paths, the language row) is kept as it was.
- **Interface language:** Simplified Chinese by default (`lang/zh-Hans.txt`); changeable through `language` in settings.txt, Homebrew or the unit's language (zh-Hant, pl, lt also ship); English is built in.
- **Tested setup:** **Samsung phone + Volvo XC90 T8 (2022)**, IHU 3.2. Real-car record of 2027-01-01 (see the [changelog](docs/CHANGELOG.md)): the hotspot and WLAN connections pass, the settings page and the Chinese screens confirmed; the **USB cable** path is a silence below our code (the car's own Android Auto app is silent on the same driver path too), swap tests (phone / cable / port) under way; other combinations have not been fully verified and are **not guaranteed to work**.
- **Official Baidu CarLife+ (Samsung etc., v3.6.3):** the official app differs from the CarWith channel in three places, all fixed:
  1. **Discovery:** the unit now listens for the phone's beacon on UDP 7999 (the phone sends one every two seconds; Baidu's own head-unit library takes the phone's address from it) and asks on UDP 8999 with a "carlifehost" query; it also listens on its own seven ports for a phone that dials in (MD-Lib mode). The /24 scan had its octet order fixed (it scanned the wrong one), and the unit's own private network is scanned as well — a Samsung hotspot usually answers on a network outside 192.168.43/44/45.x, which is the likely reason the phone was never found. `phone_address` in `AAProdigy/settings.txt` remains the manual way.
  2. **Handshake order:** the official app weighs the device info (0x18003) and the nonce (0x18048) together and refuses when the device info has not gone out first (carone's field notes); it now goes out as soon as 0x10004 arrives.
  3. **Nonce form:** the official app wants the clock nonce `2.0;yyyy-MM-dd-HH-mm-ss`, CarWith/Car+ the 32-hex one. The unit starts with hex, turns to the clock one when refused, and keeps whichever form got past (`carlife_nonce = 1` forces the clock one).
- **9-inch portrait head unit:** The app requests a **768×1024** portrait picture. Whether the phone app lays out its UI vertically depends on the app: CarWith has a portrait option; Baidu CarLife+ currently does not.
- **Driver display limitation:** CarLife uses a single video stream and works differently from CarPlay / Android Auto, so the center of the driver display currently **cannot show the map or turn cards**, only the song title and artist. This cannot be solved without rewriting the video/driver-display pipeline.

See [the detailed documentation](docs/DETAILS.md) for settings, logs, certificates, the three CarLife connections and building the app. See the [changelog](docs/CHANGELOG.md) for what changed in each version, and the [protocol notes](docs/XIAOMI_PROJECTION_RESEARCH.md) for the CarLife/CarWith research.

## Installation

**Option 1: online via Homebrew (recommended).** This repository carries a Homebrew ([SPAppstore](https://github.com/aaayd/SPAppstore)) index `spappstore.json` and packages in `packages/` (v3.6.5, rollback to v3.6.4 / v3.6.3). In Homebrew on the head unit, open **Repositories → Add repository**, enter `liuyufen2022-creator/SensusAndroidAutoPlus` and refresh, then choose **Android Auto+** under **Apps** to install or update. The unit must be able to reach raw.githubusercontent.com; if it cannot, mirror this repository to your own HTTPS host and enter the full index address instead.

**Option 2: from a USB stick.**

1. Download `SensusAndroidAutoPlus_v3.6.5.vbf` from the [latest release](https://github.com/liuyufen2022-creator/SensusAndroidAutoPlus/releases/tag/v3.6.5) ([direct download](https://github.com/liuyufen2022-creator/SensusAndroidAutoPlus/releases/download/v3.6.5/SensusAndroidAutoPlus_v3.6.5.vbf)).
2. Put the `.vbf` in a folder on a USB stick, for example `AAProdigy/`. **Do not put the `.vbf` in the USB root**: the car's own software updater may mistake it for a Gracenote update, and the app icon will not be installed.
3. In Homebrew on the head unit, select **Repositories → Install from USB** and follow the prompts.

This replaces the existing Android Auto+ installation (same application ID). The `sw_version` of this build is **DT** (v3.6.4 was **DS**, v3.6.3 was **DR**).

Thanks to **Joker** for the IHU 3.0/3.1 implementation and for bringing maps to the driver display (DIM).

## Credits and license

- [OpenAuto Prodigy](https://github.com/mrmees/openauto-prodigy) and [open-android-auto](https://github.com/mrmees/open-android-auto) by mrmees, which this app builds on and whose head-unit certificate it reuses
- [aasdk](https://github.com/opencardev/aasdk) and [openauto](https://github.com/opencardev/openauto) by opencardev
- [OpenIHU](https://github.com/x119/OpenIHU) by X119 and [sensus-sdk](https://github.com/sls13n/sensus-sdk) by sls13n
- [FFmpeg](https://ffmpeg.org), [BearSSL](https://bearssl.org), and Google's [Material Symbols](https://github.com/google/material-design-icons)
- CarLife protocol references: [carone](https://github.com/taksssss/carone) by taksssss and [QPlay](https://github.com/deku772/QPlay) by deku772

See [THIRD-PARTY.md](THIRD-PARTY.md) for full third-party notices and licenses. Android Auto+ is licensed under [GPL 3.0](LICENSE).
