# Android Auto+ 更新说明

本文件记录本 fork（在 [aaayd/SensusAndroidAutoPlus](https://github.com/aaayd/SensusAndroidAutoPlus) 基础上）的每次变更。版本号与 `app.conf` 的 `VersionName` 一致；`sw_version` 是车机比较的安装代号。

## v3.6.5（2027-01-02，sw_version DT，Version 112）——合并上游 beta 3.8.30–3.8.34

合并上游 aaayd 的十个提交（beta 3.8.30 → 3.8.34，d25a0cb）：只取上游优化，本线特色全部保留（C 侧界面文字直接中文、CarLife 有线/WLAN 路径、语言行、中文文档）。

- **音源**：`source_ours` 持久化（radio.c/settings.c）——手机播放中关车、下次以本应用为源启动时，不再追问声音归属，交还音源时记 "it was when the car was shut off, and the car goes on with it"；`session_key` 无手机时按键不再触发 sound_user。
- **地图**：`map_card` 三档 0/1/2（关/应用/本应用）+ `map_no_card`——不真要显示转向时不再告诉手机"转向由车机显示"；地图关时 command(12,0) 把驾驶员显示还给原车。
- **性能与修复**：语音按钮轮询无手机连接时 1–2ms→50ms（连接时仍 1ms），key_type 缓存上一次读懂的按键调用；`probe_many` 已耗时 ≥ ms 时跳出，不再算出超大超时。
- **界面**："Phone link" 选择从设置外观页移到首页 How to connect（asking===4）；lang 包 "App's"→"App"、删 "Phone link" 键、zh-Hant "Ours = 本程式"；5 枚图标更新。
- **测试**（WSL 全套件）：surface 123 / page 220 / page on 5.1 / core 168 / map thread / ring 61 / map colours 7 / sound decoder 8 / bluetooth 17 / bands 1 全绿；上游新故事 270–274（A9/A15）全过；cluster_test / clusterout / convert 三套件经 WSL 路径修复（cwd=OUT + 相对文件名——Windows exe 打不开 argv 里的 /mnt/... 路径）后全绿。19 个故事与 languages 4 项失败与合并前基线逐条相同（fork C 侧中文设计 vs 上游测试英文预期、WSL 字体度量），非本次合并引入。

## v3.6.4（2027-01-02，sw_version DS，Version 111）——两条线合并

origin（don2ccc）的 main 换到了上游 beta 3.8.29 基线并带它自己的 CarLife 无线实现；本线（3.6.2 基线）带全部实车验证过的优化。两者合并为一份：以 3.8.29 基线为底，把本线的优化重新适配上去。

- **取上游**：圆环七段 logo 首页与 wording 语言机制（3.8.27–3.8.29）、无线服务（AAProdigyWireless.exe）、HUD（AAProdigyHud.dll）、radio.c/bands.c、join.c、AddressKeys.qml、app-wireless.conf、docs/WIRELESS.md、他的 CarLife 无线改进（手机续播、网段字节序、小视图命名）。
- **重新适配本线**：简体中文——改用上游的 lang 文件机制：新增 `lang/zh-Hans.txt`（217 行，与 zh-Hant 同键），回退顺序改为 settings → Homebrew → 车机 → **zh-Hans 默认**；C 代码界面文字直接中文（80 处）；CarLife 有线 AOA 路径（cl_cable_run/cable_write/cl_silent_on_cable/carlife_cable/驱动句柄重开/写超时重试）移植到上游会话结构；慢链路自动降档（cl_link_check + cl_resize）；设置页溢出修复（上游几何表压缩：lineHeight 76、cardHeight [100,88]、spacing 8，mic 关状态 900→724）；fps 支持 15；THIRD-PARTY/README/DETAILS 中文文档恢复并补合并说明。
- **界面可设语言**：设置页新增「语言」行（English / 简体中文 / 繁體中文 / Polski / Lietuvių），运行时切换并重载 wording、写入 settings 持久化（命令 43）；语言包补 Language 等键，lt/pl 的长值改短形式以适配值槽；设置页几何再收紧容纳新行。真字体（雅黑）下复修：语言行框宽 540、标题 22px，高级页 Voice channel / Roundabouts 标题 24px，首页 detail 卡片加宽到 640 以三行容纳英文长文；page 测试改用具名真字体渲染，杜绝「测试绿、窗口挤」。
- **测试**：core 167 ok、page 220 ok / 0 fail、3.0 picture 81 ok、surface 123 ok；unicorn 相关套件（stories、map colours、vdp、map thread）本机无 arm64 wheel，基线相同。
- **复检（全项目）**：设备端编译零警告（car / 3.0 / wireless 三个打包变体）；core 以 -Wall -Wextra -Werror + UBSan 编译；界面几何审计扩到五种语言包 × 四个屏幕（设置/高级/驾驶员/首页）零违规——Choice 名字加自动缩字号兜底（HorizontalFit、最小 18px、宽度=到值框的距离），pl/lt 四条最长名字改短形（Dźwięk auta、Mikrofon、Ostrzeżenie、Ryšys、Garsas、Mikrofonas、Įspėjimas）；page 220 / languages 30 / core 167 全绿；unicorn 系列套件本机无 arm64 wheel（zig cc 兜底编译 sdist 亦失败），与基线相同。

## v3.6.3（2027-01-01，sw_version DR，Version 76）

### 一、官方百度 CarLife+ App 适配（三星等非小米手机）

小米 CarWith 的 CarLife 通道在 v3.6.1/v3.6.2 已实车跑通；**官方百度 CarLife+ App**（三星、OPPO、vivo、荣耀等非小米手机使用）与它在车机端有三处不同，本版全部修复：

1. **发现方式**。官方 CarLife+ 的手机在等待连接时，每 2 秒向 UDP 7999 发 beacon（百度官方车机库 WifiConnectManager 就是靠 7999 取得手机 IP），并对 UDP 8999 的查询应答。车机现在：
   - 监听 UDP 7999 的 beacon，并向 UDP 8999 发送含 "carlifehost" 的查询；
   - 在自己的 7 通道端口组（7240/8240/9240/9241/9242/9340/9440）上监听"手机反连车机"（MD-Lib 模式，`src/net.c` 的 `cl_in_*`）；
   - 修复了 /24 网段扫描的字节序错误（此前扫的是错误的一个八位组，`scan_subnet`），并新增扫描**车机自身所在网段**——三星热点的网段通常不在 192.168.43/44/45.x 之列，这正是"一直找不到手机"的最可能原因。
   - 仍找不到时，可在 `AAProdigy/settings.txt` 里用 `phone_address` 直接写手机 IP。
2. **握手顺序**。官方 CarLife+ 要求 0x18003（设备信息）先于 0x18048（授权应答 nonce）发出，否则 0x1004b 授权被拒（carone 的实测记录）。现在车机在收到 0x10004（MD_INFO）后立即先发设备信息（`src/carlife_session.c`）。
3. **nonce 格式**。官方 CarLife+ 要求时间串 `2.0;yyyy-MM-dd-HH-mm-ss`，CarWith/Car+ 要求 32 位 hex。现在默认 hex 起步，被拒后自动换时间串重试，并记住通过的那种格式，下次直接用（`carlife_nonce = 1` 仍可强制时间串，`carlife_nonce = 0` 为自动，默认）。

配套：`tests/carlife_probe.py`（PC 端车机模拟探测脚本）同步增强——UDP 7999/8999 发现、MD-Lib 反连监听、nonce 自动切换（`--nonce auto` 默认）、网段扫描修复等，与车机端 v3.6.3 行为一致，可在 PC 上对着手机复现整个握手。

### 二、CarLife 有线（USB）与 WLAN 连接支持

CarLife 手机互联原有三种连法中的"手机热点"一种；本版补全另外两种：

1. **WLAN（同一路由器）**：车机和手机连同一个 Wi-Fi 网络即可。发现机制与热点模式共用（网段扫描覆盖车机自身网段 + UDP 7999/8999 + `phone_address` 兜底），界面与文档已明确写出这种连法。
2. **数据线（有线，新功能）**：手机插上车机 USB 数据口即可，无需热点。实现（`src/usb.c` 的 `carlife_cable()` + `src/carlife_session.c` 的 `cl_cable_run()`）：
   - 车机沿 Android Auto 同一条驱动之路：把手机登记进 `aoap.dll` 的列表、复位端口让它进入配件模式（`put_into_accessory_mode`，消息按 CarLife 语境措辞）；
   - 然后在 AOA bulk 字节流上跑同一套 CarLife+ 会话。bulk 上每帧带百度车机库的 **8 字节复用头**（4 字节通道号 + 4 字节长度，大端；通道 1–6 = 命令/视频/音乐/导航/语音/触控；数据通道过线缆没有）。事实读自 QPlay 仓库（deku772/QPlay）中反编译的百度 SDK（`com.baidu.carlifevehicle.connect.AOAConnectManager` 等）及其"回环端口泵"，与 carone 的无线实现共用同一套会话逻辑；
   - 手机上的 CarLife 引擎须认这台车机的配件身份才会在线缆上应答。25 秒无任何字节时页面给出说明；若手机在线缆上跑的是 Android Auto 引擎（帧头不是 CarLife 复用头），立即提示"手机在这条数据线上说的不是 CarLife"；
   - 新设置 `carlife_cable`（默认 1）：设 0 可强制 CarLife 只用 Wi-Fi；
   - CarLife 模式下总线上没有手机时自动回落到 Wi-Fi 发现（`cl_run`），行为与从前一致。
3. **实车验证（2027-01-01 晚，三星手机 + Volvo XC90 T8（2022 款））**：无线热点与 WLAN（同一路由器）连接通过（要连好几次才成功——手机侧 CarLife 服务只在一小段时间里监听，车机自动重试）；设置页与汉化确认；有线 USB 数据线定位为手机进配件模式后 bulk 双向沉默（车机应用层排除），换件定位进行中。详见下文"实车测试记录"。

### 三、界面与文档汉化

**车机界面全部改为简体中文**：

- QML 页面：`qml/main.qml`（首页、设置、日志、询问对话框、高级设置）、`qml/Rescue.qml`（兜底页）、`qml/NumberKeys.qml`（数字键盘，含"切换/删除"键）。
- C 代码里的界面文字：`src/session.c`（连接步骤名、失败说明）、`src/usb.c`（插线提示）、`src/net.c`（Wi-Fi 发现提示）、`src/carlife_session.c`（CarLife 步骤与故障说明）、`src/dim.c`（仪表盘转向词：直行/左转/稍左转/环岛……）、`core/aa.c`（失败原因）、`core/tls.c`（TLS 警报文字）。
- 仪表盘（DIM）上的中文经 `src/words.c` 用车机 Qt 的 Volvo 字体绘制（该字体含中文，v3.6.0 起即如此）；主界面 QML 文字用车机 Qt 默认字体。若某台车机的默认字体缺中文而显示方块，请反馈（可改为显式指定 Volvo 字体族）。
- 日志保持英文（诊断用，与上游一致）；设置键名、文件路径、代码注释保持原文。
- 用词微调（应要求）：阶段名与失败原因中的“问候”改为“连接”；连接进度条第二格定为“接收”（连接 接收 加密 授权 配置 通道 运行），避免与第一格重名。
- 手机端菜单名（如 Start head unit server）在提示文字里保留英文原文并附中文，便于在手机上对照。

**文档全部汉化/重写**：

- `docs/DETAILS.md`：由英文改写为中文，并新增"CarLife 手机互联"一章（三种连法、有线实现、设置项）。
- `THIRD-PARTY.md`：译为中文。
- `README.md`：中文在前、英文在后（原有结构），补 CarLife 三种连法、有线/WLAN 说明与本文件链接。
- `docs/CHANGELOG.md`：本文件（新增）。
- `docs/XIAOMI_PROJECTION_RESEARCH.md`：保持原文（历史调研记录），顶部补实现进展注记。

**测试同步更新**：`tests/page.py`、`tests/page51.py`、`tests/emulate.py`、`tests/core_test.py`、`tests/preview.py` 中断言的界面文字全部换成新的中文文案；`core_test.py` 的日志解码由 latin-1 改为 UTF-8（C 核心现在输出中文）。全数通过（与汉化前基线一致；`unicorn` 缺失导致的模拟器故事在 ARM64/Py3.15 上本就无法运行，基线相同）。

### 四、其他修复

- **79 版**：移除 U 盘日志拷贝（实车从未触发过，排查靠拍日志页）；`core/carlife.c` 的两条界面失败原因补汉化；线缆会话开跑前重开驱动句柄，排除手机重枚举前的旧句柄残留。
- **设置页不再溢出**：行高与行距收紧（`lineHeight`/`cardHeight`/`spacing` 三张表），四种可选卡片状态（地图卡片开/关 × 麦克风开/关）的全部内容都放得进 768×1024 竖屏的页面高度——此前底部几行（全屏行、以及麦克风关时的麦克风行）被底栏盖住，既看不到也点不到。设置页另放入 `Flickable` 兜底：屏幕更小或横屏时，在标题与卡片间隙处拖拽即可滚动。

## 实车测试记录（2027-01-01 晚，IHU 3.2 + 三星手机 + Volvo XC90 T8（2022 款））

**通过**：
- CarLife 无线**热点**连接与 **WLAN（同一路由器）**连接（要连好几次才成功：手机侧 CarLife 服务只在一小段时间里监听，车机会自动重试）。
- 设置页与高级设置页：所有行完整可见可点（溢出修复生效）。
- 界面汉化全部生效（79 版补上 core/carlife.c 的两条失败原因）。
- 79 版机制在车上生效：线缆会话前重开驱动句柄、写超时重试、20 秒握手超时的中文提示。

**未解决：CarLife 与 AA 的有线（USB 线）**：
- 现象：手机进配件模式（约 0.6–1.3 秒）后 bulk 双向沉默——车机写超时（error 1460）、读 0 字节；**车机自带的 Android Auto 应用走同一条驱动路同样沉默**（`kept from the car's own Android Auto … 0 times data`），故车机应用层代码排除。
- 沉默在驱动绑定 / 线 / USB 口 / 手机四者之一。定位实验顺序：① 换另一台手机（小米）② 换确认能传数据的短线 ③ 换车上另一个 USB 口；插线时解锁手机盯"允许配件 / USB 用途"弹窗。
- 定位完成前，有线保持诊断提示状态（页面显示"手机没有在这条数据线上应答 CarLife…"或"手机不收数据"）。

**蓝牙网络共享卡顿的说明**：Bluetooth PAN 带宽约 1.5–2.5 Mbps，而 CarLife+ 一路原始 PCM 音乐就占 1.536 Mbps、加视频合计 ~3 Mbps 起——装不下故卡。79 版的自动降档（帧间隔抖动检测，向手机要更小分辨率 @15fps）缓解视频，音频仍受带宽限制；顺畅体验用 Wi-Fi 热点。

## v3.6.2（2026-12-31，sw_version DQ）

- CarLife/CarWith 视频修复：被从 NAL 中间切断的分片现在能正确解密（`core/carlife.c`）。

## v3.6.1（2026-12-30，sw_version DP）

- CarLife 手机互联首版：在原有 Android Auto 协议栈之外单独适配百度 CarLife+ 车机端协议（`core/carlife.c`、`src/carlife_session.c`、`src/net.c` 的 Wi-Fi 发现），支持小米 CarWith 的 CarLife 通道：握手、RSA/AES 加密、H.264 视频、PCM 音频、触控；设置页新增"手机互联：Android Auto / CarLife"开关。
- 另见 `docs/XIAOMI_PROJECTION_RESEARCH.md`（可行性调研）。

## v3.6.0 及更早

来自上游（aaayd/SensusAndroidAutoPlus 及其前身），见上游 README 与 git 历史。