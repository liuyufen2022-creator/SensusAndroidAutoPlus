import QtQuick 2.0

// The app's pages in a window on the PC, with what the car's program does played by a few lines: python tests/try.py
// The texts are the Chinese ones the unit shows (v3.6.3); the side panel pretends the car and the phone.
Rectangle {
    id: desk
    property real zoom: 1
    property int unit: 32
    property int phone: 0
    property int carlife: 0
    property string said: ""
    width: 1088 * zoom; height: 896 * zoom; color: "#304050"
    function p() { return page.item; }
    function tell(s) { said = (s + "\n" + said).split("\n").slice(0, 7).join("\n"); }
    function state() {
        var a = p(); a.oldUnit = unit === 30 ? 1 : 0; a.carlife = desk.carlife;
        if (desk.phone) {
            a.connected = 1; a.stage = 6; a.projecting = 1; a.guiding = 1; a.sign = 2;
            a.distance = "350 m"; a.turn = "前方路口左转"; a.songTitle = "晴天"; a.songArtist = "周杰伦"; a.playing = 1;
            a.phone = "我的手机"; a.head = desk.carlife ? "CarLife" : "Android Auto"; a.detail = "";
        } else {
            a.connected = 0; a.stage = 0; a.projecting = 0; a.guiding = 0; a.playing = 0;
            a.phone = ""; a.head = "连接你的手机";
            a.detail = "插上并解锁（如果已经插着，拔掉再插一次），或让车机连手机的 Wi-Fi 热点。";
        }
    }
    property var aaSteps: [
        { stage: 1, head: "正在连接手机", detail: "请看一下手机：它可能会要求授权。" },
        { stage: 2, head: "正在加密连接", detail: "" },
        { stage: 3, head: "等待手机确认", detail: "" },
        { stage: 4, head: "正在告诉手机屏幕的情况", detail: "" },
        { stage: 5, head: "正在打开通道", detail: "" },
        { stage: 6, head: "Android Auto", detail: "" } ]
    property var clSteps: [
        { stage: 1, head: "CarLife", detail: "正在 Wi-Fi 网络里寻找手机 ……" },
        { stage: 1, head: "已找到手机", detail: "CarLife：正在连接手机 ……" },
        { stage: 2, head: "CarLife", detail: "手机正在验证这台车 ……" },
        { stage: 3, head: "CarLife", detail: "正在加密连接 ……" },
        { stage: 4, head: "CarLife", detail: "正在告诉手机屏幕的情况 ……" },
        { stage: 6, head: "CarLife", detail: "" } ]
    Timer { id: runner; interval: 1100; repeat: true; property var steps: []; property int i: 0
        onTriggered: {
            var a = p();
            if (runner.i >= runner.steps.length) { runner.stop(); return; }
            var s = runner.steps[runner.i];
            a.stage = s.stage; a.head = s.head; a.detail = s.detail;
            a.connected = s.stage >= 1 ? 1 : 0;
            if (s.stage === 6) {
                a.projecting = 1; a.guiding = 1; a.sign = 2; a.distance = "350 m";
                a.turn = "前方路口左转"; a.songTitle = "晴天"; a.songArtist = "周杰伦"; a.playing = 1; a.phone = "我的手机";
            }
            runner.i++;
            if (runner.i >= runner.steps.length) runner.stop();
        } }
    Timer { id: again; interval: 2500; onTriggered: { desk.phone = 1; desk.state(); } }
    function stopTimers() { runner.stop(); again.stop(); }
    function run(steps, what) {
        stopTimers(); desk.phone = 0; var a = p();
        a.carlife = desk.carlife; tell("模拟" + what + "连接：开始");
        runner.steps = steps; runner.i = 0; runner.restart();
    }
    function fail() {
        stopTimers(); var a = p();
        desk.phone = 0; a.connected = 0; a.stage = 8; a.projecting = 0; a.guiding = 0; a.playing = 0;
        a.head = "连接未成功"; a.detail = "手机不接受你 U 盘里的证书。日志里有它的答复。";
        tell("模拟连接失败：第 8 阶段");
    }
    function done(what, v) {
        var a = p(), names = { 1: "重新连接", 2: "回到 Android Auto", 3: "分辨率", 4: "帧率", 5: "大小", 6: "主题", 7: "麦克风", 8: "Wi-Fi", 12: "地图", 13: "页面", 14: "启动全屏", 15: "dpi", 16: "透明度", 17: "提前帧数", 18: "实时地图", 19: "地图宽", 20: "地图高", 22: "语音声道", 23: "语音音量", 24: "环岛", 25: "转向指引", 26: "音乐", 27: "手机互联" };
        tell((names[what] || "command " + what) + "：" + v);
        if (what === 1 && desk.phone) { desk.phone = 0; state(); again.restart(); }
        if (what === 3) a.resolution = v;
        if (what === 4) a.fps = v;
        if (what === 5) { a.size = v; a.dpi = 0; }
        if (what === 6) a.night0 = v;
        if (what === 7) a.mic = v;
        if (what === 8) a.wireless = v;
        if (what === 12) { a.map = v; if (v === 3) { a.display = 2; a.mapHeld = 0; } }
        if (what === 14) a.fullScreen = v;
        if (what === 15) a.dpi = v;
        if (what === 16) a.transparency = v;
        if (what === 17) a.picturesAhead = v;
        if (what === 18) a.mapArea = v;
        if (what === 19) a.mapWidth = v;
        if (what === 20) a.mapHeight = v;
        if (what === 22) a.voiceSource = v;
        if (what === 23) a.voiceVolume = v;
        if (what === 24) a.turnPictures = v;
        if (what === 25) a.turnCard = v;
        if (what === 26) a.mapSong = v;
        if (what === 27) { desk.carlife = v; state(); }
    }
    function fresh() { var a = p(); a.night0 = 0; a.size = 100; a.dpi = 0; a.resolution = 720; a.fps = 30; a.mic = 1; a.wireless = 1; a.fullScreen = 1; a.display = 2; a.mapHeld = 0; a.map = unit === 30 ? 0 : 3; a.asking = 0; tell("恢复出厂设置"); }
    Item {
        scale: desk.zoom; transformOrigin: Item.TopLeft; width: 1088; height: 896
        Item {
            x: 20; y: 20; width: 748; height: 856; clip: true
            Loader { id: page; width: 748; height: 856; source: "../qml/main.qml"
                onLoaded: {
                    var a = item; a.safeWidth = 748; a.safeHeight = 856; a.viewWidth = 748; a.viewHeight = 856; a.layoutState = 4; a.identity = 1; a.version = "本机模拟"; a.leaf = 0;
                    a.command.connect(desk.done); desk.state(); desk.fresh();
                }
            }
        }
        Column {
            x: 792; y: 20; width: 276; spacing: 10
            Text { text: "模拟车与手机"; color: "white"; font.pixelSize: 24 }
            Repeater {
                model: ["IHU 3.1 / 3.2", "IHU 3.0", "手机已连接", "CarLife 模式", "模拟连接（AA）", "模拟连接（CarLife）", "模拟连接失败", "地图被搁置", "麦克风关闭", "仅有线", "重来"]
                Rectangle {
                    width: 276; height: 44; radius: 8
                    property bool on: index === 0 ? desk.unit === 32 : index === 1 ? desk.unit === 30 : index === 2 ? desk.phone === 1 : index === 3 ? desk.carlife === 1 : false
                    color: on ? "#e0e8f0" : "#203040"
                    Text { anchors.centerIn: parent; text: modelData; color: parent.on ? "#102030" : "white"; font.pixelSize: 18 }
                    MouseArea { anchors.fill: parent; onClicked: {
                        var a = page.item;
                        if (index === 0 || index === 1) { desk.unit = index ? 30 : 32; desk.state(); desk.fresh(); }
                        if (index === 2) { again.stop(); desk.phone = desk.phone ? 0 : 1; desk.state(); }
                        if (index === 3) { desk.carlife = desk.carlife ? 0 : 1; desk.state(); }
                        if (index === 4) { desk.carlife = 0; desk.run(desk.aaSteps, "Android Auto "); }
                        if (index === 5) { desk.carlife = 1; desk.run(desk.clSteps, "CarLife "); }
                        if (index === 6) desk.fail();
                        if (index === 7) a.mapHeld = a.mapHeld ? 0 : 1;
                        if (index === 8) a.mic = a.mic ? 0 : 1;
                        if (index === 9) a.wireless = a.wireless ? 0 : 1;
                        if (index === 10) { desk.carlife = 0; desk.unit = 32; desk.stopTimers(); desk.phone = 0; desk.state(); desk.fresh(); }
                    } }
                }
            }
            Text { text: "应用收到了什么"; color: "white"; font.pixelSize: 24 }
            Text { width: 276; text: desk.said; color: "#c0d0e0"; font.pixelSize: 18; wrapMode: Text.WordWrap }
        }
    }
}