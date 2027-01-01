#!/usr/bin/env python3
"""The page (qml/), loaded with the PC's Qt 6: that it is valid, that its buttons and fingers say the right thing, and pictures of it
in build/page/. The unit's Qt is 5.1, so everything the page uses is also looked up in a list of what was there in Qt Quick 2.0."""
import os
import re
import sys
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")
from PySide6.QtCore import QEventLoop, QPoint, QPointF, Qt, QTimer, QUrl  # noqa: E402
from PySide6.QtGui import QColor, QFont, QFontDatabase, QGuiApplication, QPointingDevice  # noqa: E402
from PySide6.QtQuick import QQuickView  # noqa: E402
from PySide6.QtTest import QTest  # noqa: E402

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "build", "page")
os.makedirs(OUT, exist_ok=True)
fails = []


def check(what, ok, detail=""):
    print(("ok    " if ok else "FAIL  ") + what + ("" if ok else "  -> %s" % (detail,)))
    if not ok: fails.append(what)


QML = {f: open(os.path.join(HERE, "qml", f), encoding="utf-8").read() for f in sorted(os.listdir(os.path.join(HERE, "qml"))) if f.endswith(".qml")}
text = re.sub(r"//.*", "", "\n".join(QML.values()))
own = {f[:-4] for f in QML}
used = set(re.findall(r"(?:^|[;{(\s])([A-Z]\w+)(?: on \w+)? \{", text))
check("only elements of Qt Quick 2.0: %s" % sorted(used), used <= {"Item", "Rectangle", "Text", "Image", "Column", "Row", "Repeater", "MouseArea", "MultiPointTouchArea", "SequentialAnimation", "NumberAnimation", "Behavior", "Flickable"} | own, used)
check("one import, version 2.0", set(re.findall(r"^import .*", text, re.M)) == {"import QtQuick 2.0"})
LACKING = re.compile(r"\bdrag\s*[.{]|\bDrag\b|\bDropArea\b|import QtQuick 2\.[1-9]|import Qt(?!Quick 2\.0)|\bCanvas\b|\bmipmap\b"
                     r"|\b(left|right|top|bottom)?[pP]adding:|=>|`|\blet\s+\w+\s*=|\bconst\s+\w"
                     r"|\.(includes|startsWith|endsWith|repeat|padStart|padEnd|find|findIndex|fill|entries|values)\("
                     r"|Object\.(assign|values|entries)|Number\.is|Math\.(sign|trunc|log10|hypot)|\bfor\s*\([^;)]* of |onPressed: \(")
for f, s in QML.items(): check("nothing the unit's Qt lacks: " + f, not LACKING.search(re.sub(r"//.*", "", s)), LACKING.search(re.sub(r"//.*", "", s)))
sizes = [int(n) for n in re.findall(r"font\.pixelSize: (\d+)", QML["main.qml"].split("-- the last lines of the log --")[0])]
check("no text under 20 px", min(sizes) >= 20, sizes)
cpp = open(os.path.join(HERE, "src", "shell.cpp"), encoding="utf-8").read()
set_by_program = set(re.findall(r'\bset\("(\w+)"', cpp))
declared = set(re.findall(r"^    property \w+ (\w+)", QML["main.qml"], re.M))
check("the page has every property the program sets", set_by_program <= declared, set_by_program - declared)
pics = set(re.findall(r'"icons/([\w-]+\.png)"', text)) | {n + ".png" for n in ("home", "settings", "log", "previous", "next", "play", "pause", "full")} | {"sign%d.png" % i for i in range(1, 17)}
check("every picture is there", pics <= set(os.listdir(os.path.join(HERE, "qml", "icons"))), pics - set(os.listdir(os.path.join(HERE, "qml", "icons"))))

app = QGuiApplication([])
for f in ("C:/Windows/Fonts/segoeui.ttf",):
    if os.path.exists(f): QFontDatabase.addApplicationFont(f)
app.setFont(QFont("Segoe UI"))
view = QQuickView()
warnings = []
view.engine().warnings.connect(lambda ws: warnings.extend(w.toString() for w in ws))
view.setResizeMode(QQuickView.SizeRootObjectToView)
view.setColor(QColor("#304050"))
view.resize(768, 1024)
view.setSource(QUrl.fromLocalFile(os.path.join(HERE, "qml", "main.qml")))
root = view.rootObject()
check("it loads", root is not None, [e.toString() for e in view.errors()])
commands, fingers, full = [], [], []
root.command.connect(lambda a, b: commands.append((a, b)))
root.finger.connect(lambda *a: fingers.append(a))
root.fullScreenAsked.connect(lambda: full.append(1))
view.show()


def put(**k):
    for n, v in k.items(): assert root.setProperty(n, v), n


def shot(name):
    loop = QEventLoop(); QTimer.singleShot(120, loop.quit); loop.exec()
    im = view.grabWindow(); im.save(os.path.join(OUT, name + ".png")); return im


FULL = dict(safeX=10, safeY=56, safeWidth=748, safeHeight=856, freeY=56, layoutState=4, viewX=10, viewY=56, viewWidth=748, viewHeight=856)
SMALL = dict(safeX=8, safeY=320, safeWidth=748, safeHeight=576, freeY=499, layoutState=3, viewX=8, viewY=499, viewWidth=748, viewHeight=397, knobSize=76, knobY=511, fullX=668, gearX=580)
lines = "\n".join("[aa] stage: TLS handshake, line %d of the log with some words in it that make it long enough to wrap around" % i for i in range(24))
put(version="0.1.0", head="连接你的手机", detail="插上并解锁（如果已经插着，拔掉再插一次），或让车机连手机的 Wi-Fi 热点。", lines=lines, identity=3, **FULL)
shot("0-no-certificate")
put(identity=2); shot("0-bad-certificate")
put(identity=1, stockApp=1); shot("1-waiting")


def tap(x, y): QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(x, y))


def find(label, item=None):
    """the middle of a text on the page"""
    if item is None: view.grabWindow()                 # a row gets its place when it is drawn
    item = item or root
    for c in item.childItems():
        if not c.isVisible(): continue
        if c.property("text") == label:
            p = c.mapToScene(QPointF(c.width() / 2, c.height() / 2)); return int(p.x()), int(p.y())
        r = find(label, c)
        if r: return r


def leaf(n): tap(10 + 748 * (2 * n + 1) // 6, 56 + 856 - 50); return root.property("leaf")


check("the bar opens the settings", leaf(1) == 1); shot("2-settings")
from PySide6.QtCore import QObject  # noqa: E402
rows = root.findChild(QObject, "settings"); low = rows.mapToScene(QPointF(0, rows.height())).y(); check("all of them are above the bar", low <= 56 + 856 - 100, low)

# the advanced screen, over a button on the settings
tap(*find("高级")); check("the advanced button opens the advanced screen", root.property("advanced") is True)
_step = root.findChild(QObject, "picturesAhead")
_c = _step.mapToScene(QPointF(_step.width() - 50, _step.height() / 2)); commands.clear(); tap(int(_c.x()), int(_c.y()))
check("frames ahead + sends command 17, one more than the default", commands == [(17, 5)], commands)
def _item(label, item=None):
    for c in (item or root).childItems():
        if not c.isVisible(): continue
        if c.property("text") == label: return c
        r = _item(label, c)
        if r: return r
def _whole_would(text):                              # the check itself: the long name that was cut off before is found to be too long
    c = _item("语音声道"); c.setProperty("text", text); r = _whole(text); c.setProperty("text", "语音声道"); return r
def _whole(label):                                    # the name of a choice ends before the values to its right begin
    c = _item(label); view.grabWindow()
    frames = [s for s in c.parentItem().childItems() if s is not c and s.width() >= 300]
    return bool(frames) and c.x() + c.property("contentWidth") + 8 <= min(s.x() for s in frames)
commands.clear(); tap(*find("车机独立")); check("the voice channel: the car's own sends command 22", commands == [(22, 1)], commands)
_t = root.findChild(QObject, "voiceVolumeTrack"); _at = lambda pc: _t.mapToScene(QPointF(_t.width() * pc / 100, _t.height() / 2)).toPoint(); _said = lambda: root.findChild(QObject, "voiceVolumeValue").property("text")
check("the voice volume: 175% as it comes", _said() == "175%", _said()); commands.clear(); QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, _at(20)); QTest.mouseMove(view, _at(60)); a = _said(); QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, _at(60))
check("the voice volume: a slide to 200%, in steps of five", a == "200%" and commands == [(23, 200)], (a, commands)); root.setProperty("voiceVolume", 200); check("and it stays", _said() == "200%")
commands.clear(); QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, _at(50)); QTest.mouseMove(view, _at(100) + QPoint(60, 0)); QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, _at(100) + QPoint(60, 0)); check("no further than 300%", commands == [(23, 300)], commands); root.setProperty("voiceVolume", 100)
check("the names on the advanced screen are whole", all(_whole(n) for n in ("语音声道", "实时地图", "环岛", "转向指引")) and not _whole_would("语音用车辆自己的音量来播报导航提示"))
check("turn by turn is the app's as it comes", root.property("turnCard") == 1 and root.property("turnPictures") == 1); commands.clear(); tap(*find("本应用")); check("turn by turn, ours: command 25", commands == [(25, 0)], commands)
commands.clear(); tap(*find("本地绘制")); check("roundabouts drawn here: command 24", commands == [(24, 0)], commands)
_live = root.findChild(QObject, "liveMap"); low = lambda: _live.mapToScene(QPointF(0, _live.height())).y(); _keys = root.findChild(QObject, "sizeKeys")
check("the live map as it comes: no field for a size", root.findChild(QObject, "mapSize").isVisible() is False)
commands.clear(); tap(*find("全部")); tap(*find("自定义")); check("Full and Custom send command 18", commands == [(18, 2), (18, 3)], commands); root.setProperty("mapArea", 3)
tap(*find("点按输入")); check("with Custom: a tap on the field brings the keys, over the page", _keys.isVisible())
def keys(text):
    for d in text: tap(*find(d, _keys))
typed = lambda: (_keys.property("wide"), _keys.property("high"), _keys.property("field"))
commands.clear(); keys("2400"); tap(*find("保存", _keys)); check("the keys write the width; a width alone is not saved", typed() == ("2400", "", 1) and _keys.isVisible() and not commands, (typed(), commands))
keys("9"); check("four digits at most", typed()[0] == "2400")
tap(*find("高度", _keys)); keys("070"); check("a tap on the other field, and they write the height; no nought in front", typed() == ("2400", "70", 2) and _keys.property("h") == 0, typed())
keys("09"); tap(*find("删除", _keys)); check("the last one away", typed()[1] == "700" and (_keys.property("w"), _keys.property("h")) == (2400, 700), typed())
tap(*find("切换", _keys)); a_ = typed()[2]; tap(*find("切换", _keys)); check("Next goes to the other field and back", (a_, typed()[2]) == (1, 2)); shot("2-size-keys")
tap(*find("保存", _keys)); check("Save sends the width and the height", commands == [(19, 2400), (20, 700)] and not _keys.isVisible(), commands)
root.setProperty("mapWidth", 2400); root.setProperty("mapHeight", 700); check("and the field shows it", find("2400 \u00d7 700") is not None)
tap(*find("2400 \u00d7 700")); check("opened again it begins with what is there", typed() == ("2400", "700", 1)); commands.clear(); tap(*find("取消", _keys)); check("Cancel sends nothing", not commands and not _keys.isVisible())
check("the advanced screen fits", low() <= 56 + 856, low()); shot("2-advanced")
root.setProperty("mapArea", 0); root.setProperty("mapWidth", 0); root.setProperty("mapHeight", 0)
tap(*find("返回")); check("back closes the advanced screen", root.property("advanced") is False)

for label, want in (("1080p", (3, 1080)), ("60", (4, 60)), ("深色", (6, 2))):
    commands.clear(); at = find(label)
    if at: tap(*at)
    check("the button \"%s\"" % label, commands == [want], (at, commands))
ask = lambda: root.property("asking")
commands.clear(); tap(*find("大")); check("another size, no phone there: no question", commands == [(5, 125)] and ask() == 0, (commands, ask())); put(size=125)
commands.clear(); tap(*find("大")); check("the same again: nothing", not commands and ask() == 0, commands)
tap(*find("DPI")); shot("2-settings-dpi"); check("the size in dpi starts where it is", ask() == 1 and root.property("dpiNew") == 168 and not commands, root.property("dpiNew"))
for label in ("-10", "-1", "+1", "+10", "+10"): tap(*find(label))
check("up and down", root.property("dpiNew") == 178, root.property("dpiNew"))
tap(10 + 374, 56 + 20); check("a tap beside it closes it, nothing is changed", ask() == 0 and not commands, commands)
tap(*find("DPI"))
for i in range(30): tap(*find("+10"))
check("not above 400", root.property("dpiNew") == 400)
for i in range(40): tap(*find("-10"))
check("not below 60", root.property("dpiNew") == 60); tap(*find("+10")); tap(384, 484); check("a tap on it does not close it", ask() == 1)
tap(*find("用这个大小")); check("used", commands == [(15, 70)] and ask() == 0, commands); put(dpi=70); check("and shown", find("70 dpi") is not None)
put(connected=1); commands.clear(); tap(*find("正常")); shot("2-settings-reconnect"); check("with a phone: the question", commands == [(5, 100)] and ask() == 2 and find("重新连接手机？") is not None, (commands, ask()))
tap(*find("稍后")); check("later: nothing more", commands == [(5, 100)] and ask() == 0 and root.property("leaf") == 1, commands); put(dpi=0, size=100)
commands.clear(); tap(*find("DPI")); tap(*find("+1")); tap(*find("用这个大小")); check("after the dpi too", commands == [(15, 135)] and ask() == 2, commands)
put(pages=1); commands.clear(); tap(*find("重新连接")); check("now: connected anew, and the pages make room for the picture", commands == [(1, 0), (13, 0)] and ask() == 0 and root.property("leaf") == 0, commands)
put(pages=0, connected=0); check("the settings again", leaf(1) == 1)
commands.clear(); tap(*find("竖屏")); check("an upright picture", commands == [(3, 1280)], commands); put(resolution=1280); shot("2-settings-portrait"); commands.clear(); tap(*find("竖屏")); check("it is the one that is used", not commands, commands)
was = {k: root.property(k) for k in ("sign", "guiding", "turn", "stage", "projecting", "pages")}
signs = lambda: [o.property("visible") for n in ("turnSign", "bannerSign") for o in root.findChildren(QObject, n)]
put(guiding=1, turn="Side Street", stage=6, sign=2, **SMALL); view.grabWindow(); some = any(signs()); shot("3-turn-named"); put(sign=0); view.grabWindow(); none = not any(signs()); shot("3-turn-unnamed"); check("a turn that the phone does not name has no arrow, others have", some and none, (some, none)); put(**was); put(**FULL); leaf(1)
put(oldUnit=1); check("which an IHU 3.0 is not offered", find("竖屏") is None and find("1080p") is not None); put(oldUnit=0)
put(resolution=720, fps=30, connected=1); commands.clear(); tap(*find("480p")); check("another resolution, with a phone: the question", commands == [(3, 480)] and ask() == 2, (commands, ask())); tap(*find("稍后"))
commands.clear(); tap(*find("60")); check("other FPS too", commands == [(4, 60)] and ask() == 2, (commands, ask())); tap(*find("稍后"))
commands.clear(); tap(*find("720p")); tap(*find("30")); check("what is used already: nothing", not commands and ask() == 0, (commands, ask())); put(connected=0)


def flip(name): f = root.findChild(QObject, name); c = f.mapToScene(QPointF(f.width() - 60, f.height() / 2)); tap(int(c.x()), int(c.y()))


def hint(name): f = root.findChild(QObject, name + "Hint"); return "" if f.property("truncated") or not f.isVisible() else f.property("text")


check("Wi-Fi's switch is hidden", find("Wi-Fi") is None); put(wireless=0); find("Wi-Fi"); shot("2-settings-cable"); check("but it is there for who has cable only", hint("wifi") == "仅有线", hint("wifi"))
commands.clear(); flip("wifi"); put(wireless=1); check("and brings it back", commands == [(8, 1)] and find("Wi-Fi") is None, commands)
check("the microphone's switch is hidden", find("麦克风") is None); put(mic=0); shot("2-settings-microphone")
rows = root.findChild(QObject, "settings"); low = rows.mapToScene(QPointF(0, rows.height())).y(); check("but it is there for who had it off, and all fits", find("麦克风") is not None and low <= 56 + 856 - 100, low)
commands.clear(); flip("microphone"); put(mic=1); check("and brings it back", commands == [(7, 1)] and find("麦克风") is None, commands)
check("what the maps need is said in full", "设为 Map" in hint("maps"), hint("maps"))
flip_maps = lambda: flip("maps")
put(connected=0, map=0, display=1); commands.clear(); flip_maps(); check("one switch for the maps on the driver display", commands == [(12, 3)] and ask() == 0, (commands, ask()))
put(connected=1); commands.clear(); flip_maps(); check("with a phone: connect it anew?", commands == [(12, 3)] and ask() == 2, (commands, ask())); root.setProperty("asking", 0)
put(map=3, display=2); commands.clear(); shot("2-settings-maps"); flip_maps(); check("off: at once, no question", commands == [(12, 0)] and ask() == 0, (commands, ask()))
put(map=3)
def along(name, k): o = root.findChild(QObject, name + "Track"); c = o.mapToScene(QPointF(o.width() * k / 100, o.height() / 2)); return QPoint(round(c.x()), round(c.y()))
told = lambda: root.findChild(QObject, "transparencyValue").property("text")
check("the turn card's transparency, where the map is on", find("透明度") is not None and told() == "20%" and hint("transparency") != "", told())
commands.clear(); QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, along("transparency", 20)); QTest.mouseMove(view, along("transparency", 60)); a = told(); shot("2-settings-transparency"); n = len(commands); QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, along("transparency", 60))
check("it follows the finger, and is told once at the end", a == "60%" and n == 0 and commands == [(16, 60)], (a, commands)); put(transparency=60); check("and stays there", told() == "60%")
commands.clear(); [(QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, along("transparency", 50)), QTest.mouseMove(view, along("transparency", k) + QPoint(d, 0)), QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, along("transparency", k) + QPoint(d, 0))) for k, d in ((0, -80), (100, 60))]
check("from 0 to 100, and no further", commands == [(16, 0), (16, 100)], commands); put(transparency=20)
rows = root.findChild(QObject, "settings"); low = lambda: rows.mapToScene(QPointF(0, rows.height())).y(); view.grabWindow(); a = low(); put(mic=0); shot("2-settings-all"); b = low(); put(mic=1); check("with every card there is, all still fits", max(a, b) <= 56 + 856 - 100, (a, b))
put(mapSong=0, connected=1); commands.clear(); check("music on the map is a switch", find("音乐") is not None and hint("song") != "", hint("song")); flip("song"); check("the phone has to hear of it: connect it anew?", commands == [(26, 1)] and ask() == 2, (commands, ask()))
root.setProperty("asking", 0); put(mapSong=1); commands.clear(); shot("2-settings-song"); flip("song"); check("and off again", commands == [(26, 0)], commands); root.setProperty("asking", 0); put(mapSong=0)
put(map=0); check("without the map they are not there", find("透明度") is None and find("音乐") is None); put(map=3)
put(mapView=0); check("the car shows something else, as far as we know: how to change that", "在车里" in hint("maps"), hint("maps")); shot("2-settings-other-view")
put(mapView=2); check("it shows the map: as ever", hint("maps") == "把仪表盘的应用设为 Map", hint("maps")); put(mapView=-1)
put(smallDisplay=1); check("no 12.3-inch display: said, on or off", "12.3 英寸" in hint("maps"), hint("maps")); shot("2-settings-small-display"); put(smallDisplay=0)
put(mapHeld=1); check("a map that is left alone says so, and how to get it back", "关掉再打开" in hint("maps"), hint("maps")); put(mapHeld=0)
put(map=0, oldUnit=1); commands.clear(); flip_maps(); shot("2-settings-weak"); check("an IHU 3.0: a warning first", not commands and ask() == 3 and find("这台车机性能不足") is not None, (commands, ask()))
tap(*find("取消")); check("cancelled: it stays off", not commands and ask() == 0, commands)
flip_maps(); tap(*find("仍然打开")); check("confirmed: on, and then the question about the phone", commands == [(12, 3)] and ask() == 2, (commands, ask()))
root.setProperty("asking", 0); put(oldUnit=0, map=0, display=2, connected=0)
commands.clear(); flip("fullScreen"); check("the switch for full screen by itself", commands == [(14, 0)], commands)
check("and the log", leaf(2) == 2); shot("3-log")
check("and home", leaf(0) == 0)
commands.clear(); at = find("重试"); tap(*at) if at else 0; check("the button \"重试\"", commands == [(1, 0)], commands)
put(connected=1); put(stage=1); put(stage=3, head="等待手机确认"); shot("4-connecting")
put(stage=8, head="连接未成功", detail="手机不接受你 U 盘里的证书。日志里有它的答复。"); shot("5-failed")
put(detail="手机没有应答。在手机的 Android Auto 设置里，菜单：Stop head unit server（停止车机服务器），再 Start head unit server（启动车机服务器）。然后按“重试”。"); shot("5-silent")
put(stage=6, head="Android Auto", detail="", phone="A phone", guiding=1, sign=2, distance="350 m", turn="Turn left onto a street with quite a long name in the old town", songTitle="A song with a long name that does not fit", songArtist="Somebody", playing=1); shot("6-left")
commands.clear(); at = find("回到 Android Auto"); tap(*at) if at else 0; check("back to Android Auto", commands == [(2, 0)], commands)
commands.clear(); tap(10 + 748 - 24 - 16 - 126, 56 + 856 - 116 - 62); tap(10 + 748 - 24 - 16 - 42, 56 + 856 - 116 - 62); check("pause and next", commands == [(10, 85), (10, 87)], commands)
put(videoBad=2); shot("7-left-alone"); commands.clear(); at = find("仍然尝试"); tap(*at) if at else 0; check("the decoder all the same", commands == [(9, 0)], commands); put(videoBad=0)
put(projecting=1); im = shot("4-projecting")
check("black under the picture, see-through outside", im.pixelColor(384, 500) == QColor("black") and im.pixelColor(384, 1000) == QColor("#304050"), im.pixelColor(384, 1000).name())
check("no text is left there", find("AAProdigy") is None)
dev = QTest.createTouchDevice()
t = QTest.touchEvent(view, dev); t.press(1, QPoint(10 + 374, 56 + 428)); t.commit()
t = QTest.touchEvent(view, dev); t.move(1, QPoint(10 + 374, 56 + 428)); t.press(2, QPoint(10, 56)); t.commit()
t = QTest.touchEvent(view, dev); t.move(1, QPoint(10 + 187, 56 + 428)); t.move(2, QPoint(10, 56)); t.commit()
t = QTest.touchEvent(view, dev); t.release(1, QPoint(10 + 187, 56 + 428)); t.move(2, QPoint(10, 56)); t.commit()
t = QTest.touchEvent(view, dev); t.release(2, QPoint(10, 56)); t.commit()
kinds = [(f[0],) + f[2:] for f in fingers]             # this Qt also tells of fingers that have not moved
check("two fingers", [k for k in kinds if k[0] < 2] == [(0, 5000, 5000), (0, 0, 0), (1, 2500, 5000), (1, 0, 0)] and set(kinds) - {(2, 5000, 5000), (2, 0, 0)} >= {(2, 2500, 5000), (3, 0, 0)}
      and {f[1] for f in fingers if f[0] == 0} == {1, 2} and all(0 <= f[2] <= 10000 and 0 <= f[3] <= 10000 for f in fingers), fingers)
fingers.clear(); put(mouseOnly=1)
QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, QPoint(384, 484)); QTest.mouseMove(view, QPoint(197, 484)); QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, QPoint(197, 484))
check("a mouse", [f[0] for f in fingers] == [0, 2, 3, 1] and fingers[0][2:] == (5000, 5000), fingers)
put(videoBad=1); shot("8-no-picture"); put(videoBad=0)
put(mouseOnly=1, **SMALL); im = shot("9-small")
check("small: the picture's place goes from edge to edge", all(im.pixelColor(x, y) == QColor("black") for x, y in ((9, 500), (9, 894), (382, 700), (754, 894))), im.pixelColor(9, 500).name())

words = lambda: tuple(root.findChild(QObject, n).property("text") for n in ("bannerFirst", "bannerSecond"))
check("above it: the next turn", words() == ("350 m", "Turn left onto a street with quite a long name in the old town") and find("350 m")[1] < 499, words())
put(distance=""); check("without a distance: what to do", words()[0].startswith("Turn left") and words()[1] == "", words()); put(distance="350 m")
from PySide6.QtGui import QImage  # noqa: E402
art = QImage(300, 300, QImage.Format_RGB32); art.fill(QColor("#c04020")); path = os.path.join(OUT, "cover0.img").replace(os.sep, "/"); art.save(path, "PNG")
put(guiding=0, cover="/" + path); im = shot("9-small-song"); check("no route: the song and its cover", words() == ("A song with a long name that does not fit", "Somebody") and im.pixelColor(8 + 68, 499 - 62).name() == "#c04020", (words(), im.pixelColor(76, 437).name()))
put(cover=""); im = shot("9-small-song-bare"); check("no cover: the app's icon", not root.findChild(QObject, "bannerCover").isVisible() and im.pixelColor(76, 437).name() != "#c04020")
put(songTitle=""); shot("9-small-name"); check("nothing to tell: the app's name", words() == ("Android Auto+", "A phone"), words())
put(songTitle="A song with a long name that does not fit", guiding=1); full_bar = root.findChild(QObject, "banner"); put(**FULL); check("not in full screen", not full_bar.isVisible()); put(**SMALL)


def press(name): g = root.findChild(QObject, name); c = g.mapToScene(QPointF(g.width() / 2, g.height() / 2)); tap(int(c.x()), int(c.y())); return int(c.x()), int(c.y())


fingers.clear(); commands.clear(); tap(8 + 374, 499 + 100); check("a finger there is the phone's, to scale", [f[0] for f in fingers if f[0] < 2] == [0, 1] and fingers[0][2:] == (5000, 2519) and not full and not commands, (fingers, full))
fingers.clear(); at = press("smallFull"); check("the button for full screen", full == [1] and not commands and not fingers and at == (706, 549), (at, full, commands)); full.clear()
at = press("smallGear"); check("the button for the settings", commands == [(13, 1)] and full == [1] and root.property("leaf") == 1 and not fingers and at == (618, 549), (at, commands, full))
root.setProperty("leaf", 0); full.clear(); commands.clear(); put(projecting=0); shot("9-home-both")
tap(384, 560); check("a tap without the picture asks for full screen, and for the phone's picture", full == [1] and commands == [(2, 0)], (full, commands))
g = root.findChild(QObject, "gear"); c = g.mapToScene(QPointF(g.width() / 2, g.height() / 2)); commands.clear(); tap(int(c.x()), int(c.y()))
check("the gear there opens the settings", commands == [(13, 1)] and full == [1, 1] and root.property("leaf") == 1, (commands, full))
put(pages=1, projecting=1, layoutState=4, **{k: v for k, v in FULL.items() if k != "layoutState"}); shot("2-settings-connected"); rows = root.findChild(QObject, "settings"); low = rows.mapToScene(QPointF(0, rows.height())).y()
check("over the phone's picture, above the bar", root.property("showing") is False and rows.isVisible() and low <= 56 + 856 - 100, low)
commands.clear(); fingers.clear(); tap(*find("打开 Android Auto")); check("and back", commands == [(13, 0)] and not fingers, commands)
leaf(0); shot("6-pages-home"); commands.clear(); tap(*find("回到 Android Auto")); check("from home too", commands == [(13, 0)], commands)
put(pages=0); check("then it is the phone's", root.property("showing") is True and root.property("leaf") == 0)
full[:] = [1]; put(projecting=0, **SMALL)
commands.clear(); tap(8 + 748 - 28 - 210, 499 + 397 - 16 - 55); check("its previous button does not", commands == [(10, 88)] and full == [1], (commands, full))
put(songTitle=""); shot("9-home-turn"); put(guiding=0, songTitle="A song"); shot("9-home-song"); put(songTitle=""); shot("9-home-live")
put(stage=0, projecting=0, connected=0, phone="", head="连接你的手机", detail="插上并解锁（如果已经插着，拔掉再插一次），或让车机连手机的 Wi-Fi 热点。"); shot("9-home-waiting")
put(identity=3); shot("9-home-no-certificate")
rescue = QQuickView(); rescue.setResizeMode(QQuickView.SizeRootObjectToView); rescue.resize(768, 1024)
rescue.setSource(QUrl.fromLocalFile(os.path.join(HERE, "qml", "Rescue.qml")))
r = rescue.rootObject()
check("the plain page loads, and has the signals", r is not None and all(hasattr(r, s) for s in ("command", "finger", "fullScreenAsked")))
for n, v in dict(FULL, head="连接你的手机", detail="插上并解锁").items(): r.setProperty(n, v)
rescue.show(); loop = QEventLoop(); QTimer.singleShot(120, loop.quit); loop.exec(); rescue.grabWindow().save(os.path.join(OUT, "10-rescue.png"))
check("no complaints from Qt", not warnings, warnings)
sys.exit("FAILED: %s" % fails if fails else 0)
