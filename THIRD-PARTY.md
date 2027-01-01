# 这些工作属于谁

Android Auto+（0.1.3 之前叫 AAProdigy）采用 GPL 3.0（`LICENSE`），即它所仿照的 OpenAuto Prodigy 的许可证。

| 部分 | 作者 | 许可证 |
|---|---|---|
| 页面的外观与配色（`qml/`）、`core/aa.c` 中消息的顺序与内容 | [OpenAuto Prodigy](https://github.com/mrmees/openauto-prodigy) 与 [open-android-auto](https://github.com/mrmees/open-android-auto)（mrmees）。它的 C++ 与 Qt 6 跑不到这台车机上，所以这里为它用 C 重新写 | GPL 3.0 |
| 也对照过 | [aasdk](https://github.com/opencardev/aasdk) 与 [openauto](https://github.com/opencardev/openauto)（GPL 3.0）、[Hyundai-Gen15-AA-Mod](https://github.com/kvonloraque/Hyundai-Gen15-AA-Mod)（GPL 3.0）、[open-headunit](https://github.com/andreknieriem/open-headunit) | 没有用它们的代码 |
| `core/`、`src/`、`tests/`：协议核心和一切与车机打交道的事 | SensusAuto、SensusMirror、RemoteLogger 与 Homebrew（aaayd）；HMI 的顺序遵循 sls13n 的 [sensus-sdk](https://github.com/sls13n/sensus-sdk) | 这里是 GPL 3.0 |
| 应用的图标（`tools/icon.*`，以及由它做出的 `assets/*.png`（转弯标志除外）、`qml/icons/app.png`） | 仿 Android Auto 的标志，换了颜色、加了个加号。Google 的标志是它的商标；这个应用不是 Google 的 | |
| `qml/icons/`（`app.png` 除外） | 由 Google 的 [Material Symbols](https://github.com/google/material-design-icons) 描画 | Apache 2.0 |
| `src/letters.h` | Google 的 [Roboto](https://github.com/googlefonts/roboto-2) Medium 的字模，以及 `qml/icons/` 的标志 | Apache 2.0 |
| `assets/letters-ja.bin` | [Noto Sans JP](https://github.com/notofonts/noto-cjk) Medium（Adobe 与 Google）的日文字模（假名、Shift JIS 的汉字），由 `tools/make-letters-ja.py` 做成 | SIL Open Font License 1.1，见 `third_party/noto-sans-jp/OFL.txt` |
| `assets/default-cert.pem`、`assets/default-key.pem` | 复用自 [OpenAuto Prodigy](https://github.com/mrmees/openauto-prodigy) 项目：它公开的车机证书。应用出示它让手机肯连接；用户可以用自己的覆盖 | GPL 3.0，随 OpenAuto Prodigy |
| `third_party/bearssl/` | [BearSSL](https://bearssl.org)（Thomas Pornin），未改动 | MIT，见 `third_party/bearssl/LICENSE.txt` |
| `third_party/ffmpeg/` | [FFmpeg](https://ffmpeg.org) 7.1.6（FFmpeg 开发者，见 `third_party/ffmpeg/CREDITS`）：它的 H.264 解码器，文件未改动。把它装进程序的 `ihu/h264/` 是我们写的 | LGPL 2.1 或更高，见 `third_party/ffmpeg/COPYING.LGPLv2.1` |
| `core/aac_tables.h` | AAC 的码本与频带，取自同一个 FFmpeg 7.1.6 的 `libavcodec/aactab.c`（Oded Shimon、Maxim Gavrilov），换了一种形式。用它们的解码器 `core/aac.c` 是我们写的 | LGPL 2.1 或更高，见 `third_party/ffmpeg/COPYING.LGPLv2.1` |
| `ihu/openihu/` | [OpenIHU](https://github.com/x119/OpenIHU)（X119） | MIT，见 `ihu/openihu/LICENSE` |
| `src/radio.c`：向车机要另一路声音的地方，以及正在放的那路在哪里读 | 仿 [SensusCarPlay](https://github.com/klusekP/SensusCarPlay-Source)（klusekP；其中车的程序之和出自 nis057489）的 `src/route.h` 与 `src/quiet.h`，它在车上这么做；这里用 C 重新写 | GPL 3.0 |
| `core/carlife.c`、`core/carlife.h`、`core/carlife_key.h`、`src/carlife_session.c`、`tests/carlife_probe.py`：百度 CarLife+ 的车机一侧 | 消息号、握手顺序与字段布局读自 [taksssss/carone](https://github.com/taksssss/carone)（GPL 3.0）；它的 Kotlin 代码没有用，这些文件为这台车机用 C / Python 重新写。无线发现与**有线 AOA bulk 复用头**（v3.6.3）的事实与 [deku772/QPlay](https://github.com/deku772/QPlay)（AGPL 3.0）对照过——包括其中反编译的百度 SDK（`com.baidu.carlifevehicle.connect.*`）与它的回环端口泵——没有用它的代码 | 这里是 GPL 3.0 |

唯一捆绑的证书是从 OpenAuto Prodigy 复用的公开、共享的车机证书（见上），不是秘密，也不是从 Volvo 拿的。里面没有 Volvo 的文件或钥匙，也没有车主的私钥。"Android Auto"是 Google 的商标。
本项目与其中任何一方均无关联。