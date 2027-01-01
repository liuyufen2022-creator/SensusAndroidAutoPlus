// AAProdigy - the pages around the phone's picture, and the fingers on it, always dark, in Material Design 3 with the colours of SPAppstore. The program draws the
// picture itself, over everything here (src/screen.c), and sets the properties below from what it knows (src/shell.cpp).
// The texts of these pages are in Chinese (the fork's users are in mainland China); the unit's Qt has Volvo's font, which covers them.
import QtQuick 2.0

Item {
    id: plane
    width: 768; height: 1024

    // ---- set by the program ----
    property int safeX: 0
    property int safeY: 0
    property int safeWidth: 0
    property int safeHeight: 0
    property int freeY: 0                          // on the home screen a banner of the unit covers what is above
    property int viewX: 0                          // the phone's picture: the whole place, in the small view all that is free
    property int viewY: 0
    property int viewWidth: 0
    property int viewHeight: 0
    property int knobSize: 76                      // the two buttons on it in the small view; the program leaves holes in the picture for them
    property int knobY: 0
    property int gearX: 0
    property int fullX: 0
    property int layoutState: 0                    // 3: a place on the home screen, 4: full screen
    property int mouseOnly: 0
    property int stage: 0                          // 1 to 6: how far the connection is, 7 ended, 8 failed
    property int got: 0                            // the last step reached, kept when it fails there
    property int connected: 0
    property int projecting: 0
    property int videoBad: 0                       // 1: the decoder does not work, 2: it is left alone until the user wants it, 3: an IHU 3.0's does not start
    property int planeRows: 0                      // an IHU 3.0: the unit itself draws the picture under this window, so many rows from the top of the place
    property int stockApp: 0
    property int identity: 0                       // 1: the certificate is good, 2: it cannot be used, 3: there is none, 0: not looked yet
    property bool lacking: identity > 1
    property int guiding: 0
    property int sign: 0
    property int playing: 0
    property string head: ""
    property string detail: ""
    property string turn: ""
    property string distance: ""
    property string songTitle: ""
    property string songArtist: ""
    property string cover: ""                      // the file of the song's picture
    property string phone: ""
    property string lines: ""
    property string version: ""
    property int resolution: 720
    property int fps: 30
    property int size: 100
    property int dpi: 0                            // a size of the user's own, 0: as "size" says
    property int dpiNormal: 134                    // what size 100 is in dpi
    property int dpiNew: 0
    property int asking: 0                         // a question over the settings, 1: how many dpi, 2: connect the phone anew?, 3: maps on a weak unit?
    function pickSize(v) {
        if (v === 0) { dpiNew = dpi > 0 ? dpi : Math.round(dpiNormal * size / 100); asking = 1; }
        else if (dpi > 0 || v !== size) { command(5, v); askAnew(); }
    }
    function pickDpi() { if (dpiNew !== dpi) { command(15, dpiNew); askAnew(); } else asking = 0; }
    function pickMaps(on) { if (!on) command(12, 0); else if (oldUnit) asking = 3; else mapsOn(); }
    function mapsOn() { command(12, 3); askAnew(); }     // the phone is told of the map at the start as well
    function askAnew() { asking = connected ? 2 : 0; }      // the phone is told these things once, at the start
    function connectAnew() { asking = 0; leaf = 0; command(1, 0); if (pages) command(13, 0); }
    function step(n) { dpiNew = Math.max(60, Math.min(400, dpiNew + n)); }
    property int night0: 0                         // the colours of Android Auto itself, not of these pages
    property int mic: 1
    property int wireless: 1
    property int carlife: 0                        // 1: CarLife+ (CarWith / Car+ / CarLife) on Wi-Fi instead of Android Auto
    property int display: 2
    property int fullScreen: 1                     // by itself, when it is opened and when the car starts
    property int oldUnit: 0                        // 1: an IHU 3.0
    property int mapHeld: 0                        // the live map is left alone, as a run ended while it was starting
    property int smallDisplay: 0                   // 1: not the 12.3-inch driver display, which alone shows a map
    property int mapView: -1                       // what the car has the driver display show, 2 is taken for the map, -1: not known
    property int map: 0                            // a small map on the driver display, 1: when no route runs, 2: always, 3: a live one
    property int mapSong: 0                        // 1: the song is below that live map
    property int transparency: 20                  // of the card with the next turn on that live map, in percent
    property int mapWidth: 0                        // the live map's picture in a size of its own, for a driver display theme that shows more; 0: 640x480
    property int mapHeight: 0
    property int turnCard: 1                        // the next turn on the live map: 0 our card, 1 the one the phone draws itself
    property int turnPictures: 1                    // 1: a roundabout is shown with the navigation app's own picture
    property int voiceVolume: 175                   // how loud directions and the assistant are beside the music, in percent of how the phone sends them
    property int voiceSource: 0                     // 1: directions and the assistant on the car's own source for them, with its own volume
    property int oldUnit30: 0                       // an IHU 3.0, which has none of that
    property int mapArea: 0                         // how much of the live map the driver display's theme leaves free: 0 as the car's own, 1 larger, 2 all of it
    property int picturesAhead: 4                   // how many pictures the phone sends over a cable before an answer; fewer is quicker to the touch
    property int pages: 0                          // 1: these pages although the phone's picture could be shown, from the small view's gear

    signal fullScreenAsked()
    signal command(int what, int value)            // 1 try again, 2 back to Android Auto, 3 resolution (1280: upright, 720 x 1280), 4 fps, 5 size, 6 colours, 7 microphone, 8 wireless, 9 the decoder all the same, 10 a key, 11 the driver display, 12 its map, 13 the pages instead of the phone's picture, 14 full screen by itself, 15 the size in dpi, 16 how transparent the turn card on the live map is, 26 the song below that map, 27 connection: Android Auto or CarLife
    signal finger(int kind, int id, int x, int y)  // 0 down, 1 up, 2 moved, 3 that was all of a move; 1/10000 of the picture

    property bool full: layoutState === 4
    property bool small: layoutState === 3
    property bool showing: (full || (small && planeRows === 0)) && projecting === 1 && videoBad === 0 && pages === 0
    property int leaf: 0                           // 0 home, 1 settings, 2 log
    property bool advanced: false                   // the advanced settings, over everything, from a button on the settings
    function openSettings() { leaf = 1; command(13, 1); fullScreenAsked(); }
    function openPhone() { if (pages) command(13, 0); else command(2, 0); }
    function openFull() { if (stage === 6 && projecting === 0 && pages === 0) command(2, 0); fullScreenAsked(); }      // left in the phone's menu: back to it at once
    onStageChanged: { if (stage < 7) got = stage; }
    onConnectedChanged: { if (!connected) { got = 0; if (asking === 2) asking = 0; } }
    onLeafChanged: asking = 0
    onFullChanged: asking = 0
    onShowingChanged: { if (showing) { leaf = 0; advanced = false; } }

    // ---- the colours, by the role they play: Material Design 3, dark, as SPAppstore ----
    property color back: "#131314"
    property color card: "#1e1f20"
    property color raised: "#2b2c2e"               // what can be pressed, and is not the main thing
    property color line: "#444746"
    property color ink: "#e3e3e3"
    property color soft: "#c4c7c5"
    property color primary: "#a8c7fa"              // the main thing to do
    property color overPrimary: "#062e6f"
    property color tonal: "#364050"
    property color overTonal: "#d7e3f8"
    property color chosen: "#004a77"               // the one that is used, and signs
    property color overChosen: "#c2e7ff"
    property color wrong: "#f2b8b5"

    Rectangle {                                    // everything outside of the app's place stays see-through
        x: plane.safeX; y: plane.safeY; width: plane.safeWidth; height: plane.safeHeight
        color: plane.showing && plane.full ? (plane.planeRows > 0 ? "transparent" : "black") : plane.back
    }

    // ---- above the small view ----
    Banner { objectName: "banner"; visible: plane.small && height >= 110; x: plane.safeX; y: plane.safeY; width: plane.safeWidth; height: plane.freeY - plane.safeY }

    // ---- the phone's picture: only the fingers on it ----
    Item {
        id: glass
        visible: plane.showing
        x: plane.viewX; y: plane.viewY; width: plane.viewWidth; height: plane.planeRows > 0 ? plane.planeRows : plane.viewHeight
        Rectangle { anchors.fill: parent; color: "black"; visible: plane.planeRows === 0 }
        function tell(kind, id, x, y) {
            plane.finger(kind, id, Math.round(x * 10000 / Math.max(1, width)), Math.round(y * 10000 / Math.max(1, height)));
        }
        MultiPointTouchArea {
            anchors.fill: parent
            enabled: plane.showing && plane.mouseOnly === 0
            minimumTouchPoints: 1; maximumTouchPoints: 5
            onPressed: { for (var i = 0; i < touchPoints.length; i++) glass.tell(0, touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y); }
            onUpdated: {
                for (var i = 0; i < touchPoints.length; i++) glass.tell(2, touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y);
                glass.tell(3, 0, 0, 0);
            }
            onReleased: { for (var i = 0; i < touchPoints.length; i++) glass.tell(1, touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y); }
            onCanceled: { for (var i = 0; i < touchPoints.length; i++) glass.tell(1, touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y); }
        }
        MouseArea {
            anchors.fill: parent
            enabled: plane.showing && plane.mouseOnly === 1
            visible: enabled
            onPressed: glass.tell(0, 0, mouse.x, mouse.y)
            onPositionChanged: { glass.tell(2, 0, mouse.x, mouse.y); glass.tell(3, 0, 0, 0); }
            onReleased: glass.tell(1, 0, mouse.x, mouse.y)
            onCanceled: glass.tell(1, 0, 0, 0)
        }
    }

    // ---- the small view with the phone's picture in it: two buttons on it, at the top right ----
    Item {
        visible: plane.showing && plane.small
        Knob { objectName: "smallGear"; strong: true; width: plane.knobSize; height: width; sign: "settings"; x: plane.gearX; y: plane.knobY; onHit: plane.openSettings() }
        Knob { objectName: "smallFull"; strong: true; width: plane.knobSize; height: width; sign: "full"; x: plane.fullX; y: plane.knobY; onHit: plane.openFull() }
    }

    // ---- the small view without it ----
    Item {
        id: tile
        visible: plane.small && !plane.showing
        x: plane.safeX + 28; y: plane.freeY + 16; width: plane.safeWidth - 56; height: plane.safeY + plane.safeHeight - plane.freeY - 32
        property bool live: plane.stage === 6
        property bool song: live && plane.songTitle !== ""
        MouseArea { anchors.fill: parent; onClicked: plane.openFull() }
        Turn { visible: tile.live && plane.guiding === 1; width: parent.width - 108; height: tile.song ? parent.height - 130 : parent.height; large: 60 }
        Column {
            visible: !(tile.live && plane.guiding === 1)
            width: parent.width - 108; spacing: 10
            y: ((tile.song ? parent.height - 130 : parent.height) - height) / 2
            Text { width: parent.width; elide: Text.ElideRight; font.pixelSize: 40; color: plane.ink; textFormat: Text.PlainText
                   text: tile.live ? (plane.carlife ? "CarLife" : "Android Auto") : plane.lacking ? "还差一样东西" : plane.head }
            Text { width: parent.width; visible: text !== ""; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; font.pixelSize: 26; color: plane.soft; textFormat: Text.PlainText
                   text: tile.live ? "点按打开" + (plane.phone !== "" ? "：" + plane.phone : "") : plane.lacking ? "点按查看原因" : plane.detail }
        }
        Song { visible: tile.song; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
               height: 110 }
        Knob { objectName: "gear"; strong: true; width: 92; height: 92; sign: "settings"; anchors { right: parent.right; top: parent.top } onHit: plane.openSettings() }
    }

    // ---- in full screen, as long as there is no picture ----
    Item {
        id: page
        property int touched: -1                   // of the bar below
        visible: plane.full && !plane.showing
        x: plane.safeX + 24; y: plane.safeY + 20; width: plane.safeWidth - 48; height: plane.safeHeight - 20 - 116

        // -- home --
        Item {
            anchors.fill: parent
            visible: plane.leaf === 0
            Card {
                id: status
                width: parent.width; height: plane.lacking ? parent.height : 416
                Rectangle {
                    id: badge
                    x: 28; y: 28; width: 112; height: 112; radius: 28; color: plane.chosen
                    Image { anchors.centerIn: parent; width: 88; height: 88; source: "icons/android-on.png" }
                }
                Column {
                    anchors { left: badge.right; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: badge.verticalCenter }
                    Text { text: plane.phone !== "" && plane.connected ? plane.phone : (plane.carlife ? "CarLife" : "Android Auto"); textFormat: Text.PlainText; width: parent.width; elide: Text.ElideRight; color: plane.soft; font.pixelSize: 24 }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText
                        text: plane.identity === 3 ? "证书加载失败" : plane.identity === 2 ? "你的证书不可用"
                            : plane.videoBad ? "已连接，但没有画面" : plane.stage === 6 && plane.projecting === 0 ? (plane.carlife ? "CarLife 已连接" : "Android Auto 已连接") : plane.head
                        color: plane.stage === 8 || plane.lacking || plane.videoBad ? plane.wrong : plane.ink; font.pixelSize: 36
                    }
                }
                Text {
                    x: 28; y: 160; width: parent.width - 56; height: 104; visible: !plane.lacking
                    wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: plane.videoBad === 2 ? "上一次运行结束时，车的视频解码器正在启动，因此这次把它搁在一边。只在停车时再试。"
                        : plane.videoBad === 3 ? "车的视频解码器启动不了。拔掉手机，等十秒钟，再插上。"
                        : plane.videoBad ? "车的视频解码器用不了。日志里写明了卡在哪一步。" : plane.detail
                    color: plane.soft; font.pixelSize: 25
                }
                Row {                              // how far the connection is
                    x: 28; y: 268; spacing: 8; visible: !plane.lacking
                    Repeater {
                        model: ["连接", "接收", "加密", "授权", "配置", "通道", "运行"]
                        Item {
                            width: (status.width - 56 - 48) / 7; height: 32
                            property int reached: plane.stage === 6 ? 7 : Math.max(plane.got, plane.connected)
                            Rectangle {
                                id: bar
                                width: parent.width; height: 6; radius: 3
                                property bool here: index === parent.reached && plane.connected > 0 && plane.stage < 7
                                color: index < parent.reached || (index === 0 && plane.connected) || here ? plane.primary : plane.line
                                SequentialAnimation on opacity {
                                    running: bar.here && page.visible; loops: Animation.Infinite
                                    onRunningChanged: { if (!running) bar.opacity = 1; }
                                    NumberAnimation { from: 1; to: 0.3; duration: 700 }
                                    NumberAnimation { from: 0.3; to: 1; duration: 700 }
                                }
                            }
                            Text { y: 10; text: modelData; color: plane.soft; font.pixelSize: 20 }
                        }
                    }
                }
                Row {
                    x: 28; y: 322; spacing: 16; visible: !plane.lacking
                    Press { visible: plane.videoBad === 2; width: 300; strong: true; label: "仍然尝试"; onHit: plane.command(9, 0) }
                    Press { visible: !plane.carlife && plane.stage === 6 && (plane.projecting === 0 || plane.pages === 1) && plane.videoBad === 0; width: 360; strong: true; label: "回到 Android Auto"; onHit: plane.openPhone() }
                    Press { width: 240; strong: plane.stage > 6; label: "重试"; onHit: plane.command(1, 0) }
                }
                Column {                           // the one thing the user has to bring
                    visible: plane.lacking
                    x: 28; y: 176; width: parent.width - 56; spacing: 18
                    Text { width: parent.width; wrapMode: Text.WordWrap; color: plane.ink; font.pixelSize: 26
                           text: plane.identity === 2 ? "U 盘里放的两个证书文件不配对，或者已损坏。日志里有更多说明。"
                                                      : "内置证书加载失败。应用文件可能损坏了；重新安装一次应该能解决。日志里有更多说明。" }
                    Text { width: parent.width; wrapMode: Text.WordWrap; color: plane.soft; font.pixelSize: 26; lineHeight: 1.25; textFormat: Text.PlainText
                           text: plane.identity === 2 ? "把那两个文件从 U 盘上拿走，即可改用内置证书；或者换上配对的 headunit.crt 和 headunit.key。"
                                                      : "Android Auto+ 自带证书，通常什么都不用准备。要用自己的证书，请把配对的 headunit.crt 和 headunit.key 放进 U 盘里名为 AAProdigy 的文件夹。" }
                }
            }
            Card {
                id: way
                visible: !plane.lacking && plane.stage === 6 && plane.guiding === 1
                anchors { top: status.bottom; topMargin: 16 }
                width: parent.width; height: 150
                Turn { x: 24; width: parent.width - 48; height: parent.height }
            }
            Card {
                visible: !plane.lacking && plane.stage === 6 && plane.songTitle !== ""
                anchors { bottom: parent.bottom }
                width: parent.width; height: 124
                Song { x: 24; width: parent.width - 40; height: parent.height }
            }
            Card {                                 // nothing connected: the two ways
                visible: !plane.lacking && !plane.connected
                anchors { top: status.bottom; topMargin: 16; bottom: parent.bottom }
                width: parent.width; clip: true
                Text { x: 28; y: 20; width: parent.width - 56; wrapMode: Text.WordWrap; color: plane.soft; font.pixelSize: 24; lineHeight: 1.15; textFormat: Text.PlainText
                       text: plane.carlife
                           ? "Wi-Fi 版 CarLife：让手机和车机在同一个网络里——车机连手机的热点、手机连车机的热点，或两者连同一个路由器的 Wi-Fi。在手机上打开 CarLife、Car+ 或 CarWith，发起到这台车的无线连接。用数据线连接时，插上即可，手机上的 CarLife/CarWith 选择有线连接。"
                           : "有线：插上手机并解锁。" + "已经插着也没关系。本应用打开期间，车机自带的 Android Auto 不会占用手机。"
                           + (plane.wireless ? "\n\nWi-Fi：让车机连手机的热点。在手机的 Android Auto 设置里连点“版本号”十次打开开发者模式，然后菜单：Start head unit server（启动车机服务器）。" : "") }
            }
        }

        // -- settings --
        // The rows are compact enough that all of them fit the page of the units the app was built for; the Flickable
        // is the safety net for a screen too small for that (drag over the title and the gaps between cards).
        Flickable {
            objectName: "settingsScroll"
            visible: plane.leaf === 1
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: rows.height
            flickableDirection: Flickable.VerticalFlick
            Column {
            objectName: "settings"
            property bool carded: plane.display > 0 && plane.map === 3 && !plane.smallDisplay
            property int more: (plane.mic ? 0 : 1) + (carded ? 2 : 0)      // cards that are not always there
            property int lineHeight: [70, 64, 58, 52][more]
            property int cardHeight: [84, 84, 72, 64][more]
            id: rows
            width: parent.width; spacing: [8, 10, 8, 6][more]
            Item {
                width: parent.width; height: 60
                Text { anchors.verticalCenter: parent.verticalCenter; text: "设置"; color: plane.ink; font.pixelSize: 38 }
                Press { visible: plane.stage === 6 && plane.videoBad === 0; anchors.right: parent.right; width: 330; height: 60; strong: true; label: plane.carlife ? "打开 CarLife" : "打开 Android Auto"; onHit: plane.openPhone() }
                Press { objectName: "advancedOpen"; anchors.right: parent.right; anchors.rightMargin: plane.stage === 6 && plane.videoBad === 0 ? 342 : 0; width: 160; height: 60; label: "高级"; onHit: plane.advanced = true }
            }
            Card {                                 // how Android Auto looks
                width: parent.width; height: looks.height + 8
                Column {
                    id: looks
                    y: 4; width: parent.width
                    Choice { width: parent.width; height: rows.lineHeight; name: "手机互联"; values: [0, 1]; texts: ["Android Auto", "CarLife"]; now: plane.carlife; onPicked: plane.command(27, value) }
                    Choice { width: parent.width; height: rows.lineHeight; name: "主题"; values: [0, 1, 2]; texts: ["自动", "浅色", "深色"]; now: plane.night0; onPicked: plane.command(6, value) }
                    Choice { width: parent.width; height: rows.lineHeight; name: "大小"; values: [80, 100, 125, 0]; texts: ["小", "正常", "大", plane.dpi > 0 ? plane.dpi + " dpi" : "DPI"]; now: plane.dpi > 0 ? 0 : plane.size; onPicked: plane.pickSize(value) }
                    Choice { width: parent.width; height: rows.lineHeight; name: "分辨率"; values: plane.oldUnit ? [480, 720, 1080] : [480, 720, 1080, 1280]; texts: ["480p", "720p", "1080p", "竖屏"]; now: plane.resolution; onPicked: { if (value !== now) { plane.command(3, value); plane.askAnew(); } } }
                    Choice { width: parent.width; height: rows.lineHeight; name: "FPS"; values: [30, 60]; texts: ["30", "60"]; now: plane.fps; onPicked: { if (value !== now) { plane.command(4, value); plane.askAnew(); } } }
                }
            }
            Flip { objectName: "maps"; width: parent.width; height: rows.cardHeight; name: "仪表盘地图"; now: plane.display > 0 && plane.map > 0 ? 1 : 0; onPicked: plane.pickMaps(value)
                   hint: plane.smallDisplay ? "只有转向提示：地图需要 12.3 英寸的屏幕" : now && plane.mapHeld ? "重启后停用了。关掉再打开重试。"
                       : now && plane.mapView >= 0 && plane.mapView !== 2 ? "那里没有地图？在车里把它的应用设为 Map" : "把仪表盘的应用设为 Map" }
            Slide { objectName: "transparency"; visible: rows.carded; width: parent.width; height: rows.cardHeight; name: "透明度"; hint: "地图上的转向卡片"; now: plane.transparency; onPicked: plane.command(16, value) }
            Flip { objectName: "song"; visible: rows.carded; width: parent.width; height: rows.cardHeight; name: "音乐"; hint: "歌曲显示在地图下方"; now: plane.mapSong; onPicked: { plane.command(26, value); plane.askAnew(); } }      // the phone has to draw its map higher
            Row {
                width: parent.width; spacing: rows.spacing
                Flip { objectName: "wifi"; visible: !plane.wireless; width: (parent.width - parent.spacing) / 2; height: rows.cardHeight; name: "Wi-Fi"; hint: "仅有线"; now: plane.wireless; onPicked: plane.command(8, value) }      // as the microphone below
                Flip { objectName: "fullScreen"; width: plane.wireless ? parent.width : (parent.width - parent.spacing) / 2; height: rows.cardHeight; name: "全屏"; hint: "启动时进入全屏"; now: plane.fullScreen; onPicked: plane.command(14, value) }
            }
            Flip { objectName: "microphone"; visible: !plane.mic; width: parent.width; height: rows.cardHeight; name: "麦克风"; now: plane.mic; onPicked: plane.command(7, value) }      // only for who had it off: else there is no way back
            }
        }

        // -- the last lines of the log --
        Item {
            visible: plane.leaf === 2
            anchors.fill: parent
            Text { id: logs; text: "日志"; color: plane.ink; font.pixelSize: 38 }
            Text { anchors { right: parent.right; baseline: logs.baseline }
                   text: "Android Auto+ " + plane.version; color: plane.soft; font.pixelSize: 22 }
            Card {
                anchors { top: logs.bottom; topMargin: 12; bottom: parent.bottom }
                width: parent.width; clip: true
                Text { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
                       text: plane.lines; textFormat: Text.PlainText; color: plane.soft; font.pixelSize: 18; wrapMode: Text.WrapAnywhere }
            }
        }
    }

    // ---- the bar at the bottom ----
    Rectangle {
        visible: page.visible
        x: plane.safeX; y: plane.safeY + plane.safeHeight - 100; width: plane.safeWidth; height: 100
        color: plane.card
        Row {
            anchors.fill: parent
            Repeater {
                model: ["home", "settings", "log"]
                Item {
                    width: plane.safeWidth / 3; height: 100
                    Rectangle { x: (parent.width - width) / 2; y: 9; width: 116; height: 52; radius: 26; color: plane.leaf === index ? plane.chosen : page.touched === index ? plane.raised : "transparent" }
                    Image { x: (parent.width - width) / 2; y: 15; width: 40; height: 40; smooth: true; source: "icons/" + modelData + ".png" }
                    Text { y: 65; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: ["主页", "设置", "日志"][index]; font.pixelSize: 20; font.bold: plane.leaf === index; color: plane.leaf === index ? plane.ink : plane.soft }
                    MouseArea { anchors.fill: parent; onPressed: page.touched = index; onReleased: page.touched = -1; onCanceled: page.touched = -1; onClicked: { plane.leaf = index; if (index === 0 && plane.stage !== 6 && plane.pages) plane.command(13, 0); } }
                }
            }
        }
    }

    // ---- a question over all of it ----
    Item {
        visible: page.visible && plane.asking > 0
        x: plane.safeX; y: plane.safeY; width: plane.safeWidth; height: plane.safeHeight
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.6 }
        MouseArea { objectName: "beside"; anchors.fill: parent; onClicked: plane.asking = 0 }
        Rectangle {
            anchors.centerIn: parent
            width: 660; height: words.height + 56; radius: 28; color: plane.raised
            MouseArea { anchors.fill: parent }     // ask: a finger between the buttons does not close it
            Column {
                id: words
                x: 28; y: 28; width: parent.width - 56; spacing: 24
                Text { width: parent.width; color: plane.ink; font.pixelSize: 34; text: plane.asking === 1 ? "画面大小（dpi）" : plane.asking === 3 ? "这台车机性能不足" : "重新连接手机？" }
                Text { width: parent.width; wrapMode: Text.WordWrap; color: plane.soft; font.pixelSize: 25
                       text: plane.asking === 1 ? "数值越大，画面越大。正常为 " + plane.dpiNormal + "。"
                           : plane.asking === 3 ? "仪表盘开着地图时，性能不会太好。"
                           : "重新连接之后生效。音乐会停几秒钟。" }
                Row {
                    visible: plane.asking === 1; spacing: 12
                    Press { width: 104; label: "-10"; onHit: plane.step(-10) }
                    Press { width: 104; label: "-1"; onHit: plane.step(-1) }
                    Text { width: 140; height: 76; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: plane.dpiNew; color: plane.ink; font.pixelSize: 46 }
                    Press { width: 104; label: "+1"; onHit: plane.step(1) }
                    Press { width: 104; label: "+10"; onHit: plane.step(10) }
                }
                Row {
                    spacing: 16
                    Press { width: 294; label: plane.asking === 2 ? "稍后" : "取消"; onHit: plane.asking = 0 }
                    Press { width: 294; strong: true; label: plane.asking === 1 ? "用这个大小" : plane.asking === 3 ? "仍然打开" : "重新连接"
                            onHit: { if (plane.asking === 1) plane.pickDpi(); else if (plane.asking === 3) plane.mapsOn(); else plane.connectAnew(); } }
                }
            }
        }
    }

    // ---- the advanced settings, over all of it (reached from a button on the settings) ----
    Item {
        objectName: "advancedPage"
        visible: page.visible && plane.advanced
        x: plane.safeX; y: plane.safeY; width: plane.safeWidth; height: plane.safeHeight
        Rectangle { anchors.fill: parent; color: plane.back }
        MouseArea { anchors.fill: parent }     // nothing leaks through to the page behind
        Column {
            x: 24; y: 20; width: parent.width - 48; spacing: 16
            Item {
                width: parent.width; height: 60
                Press { width: 120; height: 60; label: "返回"; onHit: plane.advanced = false }
                Text { anchors { left: parent.left; leftMargin: 140; verticalCenter: parent.verticalCenter } text: "高级"; color: plane.ink; font.pixelSize: 38 }
            }
            Step { objectName: "picturesAhead"; width: parent.width; height: 100; name: "提前发送的帧数（有线）"; hint: "少：触控更跟手。多：画面更流畅。"; now: plane.picturesAhead; lo: 1; hi: 12; onPicked: plane.command(17, value) }
            Slide { objectName: "voiceVolume"; width: parent.width; height: 100; name: "语音音量"; hint: "导航提示、语音助手"; now: plane.voiceVolume; lo: 50; hi: 300; by: 5; onPicked: plane.command(23, value) }
            Card {
                objectName: "voiceSource"; visible: plane.oldUnit30 === 0
                width: parent.width; height: 88
                Choice { width: parent.width; height: 88; name: "语音声道"; values: [0, 1]; texts: ["随音乐", "车机独立"]; now: plane.voiceSource; onPicked: plane.command(22, value) }
            }
            Card {
                objectName: "turnCard"; width: parent.width; height: 88
                Choice { width: parent.width; height: 88; name: "转向指引"; values: [0, 1]; texts: ["本应用", "手机应用"]; now: plane.turnCard; onPicked: plane.command(25, value) }
            }
            Card {
                objectName: "turnPictures"; width: parent.width; height: 88
                Choice { width: parent.width; height: 88; name: "环岛"; values: [0, 1]; texts: ["本地绘制", "应用图片"]; now: plane.turnPictures; onPicked: plane.command(24, value) }
            }
            Card {                                 // the live map: as the car has it, all of what the unit sends, or a picture of one's own size
                objectName: "liveMap"
                width: parent.width; height: plane.mapArea === 3 ? 176 : 88
                Choice { width: parent.width; height: 88; name: "实时地图"; values: [0, 2, 3]; texts: ["标准", "全部", "自定义"]; now: plane.mapArea === 1 ? 0 : plane.mapArea; onPicked: plane.command(18, value) }
                Item {
                    visible: plane.mapArea === 3
                    y: 88; width: parent.width; height: 88
                    Text { x: 24; height: 64; verticalAlignment: Text.AlignVCenter; text: "分辨率"; color: plane.ink; font.pixelSize: 27 }
                    Rectangle {
                        objectName: "mapSize"
                        anchors.right: parent.right; anchors.rightMargin: 16
                        width: 480; height: 64; radius: 32; color: plane.back
                        Text { anchors.centerIn: parent; text: plane.mapWidth > 0 && plane.mapHeight > 0 ? plane.mapWidth + " \u00d7 " + plane.mapHeight : "点按输入"; color: plane.mapWidth > 0 && plane.mapHeight > 0 ? plane.ink : plane.soft; font.pixelSize: 26 }
                        MouseArea { anchors.fill: parent; onClicked: sizeKeys.open(plane.mapWidth, plane.mapHeight) }
                    }
                }
            }
        }
        NumberKeys { id: sizeKeys; objectName: "sizeKeys"; anchors.fill: parent; onAccepted: { plane.command(19, w); plane.command(20, h) } }
    }
}
