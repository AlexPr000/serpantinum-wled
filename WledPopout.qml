import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQuick.Layouts
import qs as Shell
import qs.reusables
import qs.sdk

PanelWindow {
    id: root

    property var plugin: null
    property var controller: null
    property var bar: null

    readonly property var main: plugin ? plugin.main : null
    signal clicked()

    screen: root.controller.screen

    WlrLayershell.namespace: "serpantinum-plugin-" + (plugin ? plugin.id : "dofus.wled")
    WlrLayershell.layer: WlrLayer.Overlay
    focusable: false
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    mask: Region {
        item: (root.isVisible || menuContainer.animProgress > 0.001) ? menuContainer : null
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function s(val) { return Shell.Scaler.s(val); }

    property bool isVisible: root.controller.isVisible
    property real targetX: root.controller.targetX
    property real targetY: root.controller.targetY
    property bool alignRight: root.controller.alignRight
    property bool alignBottom: root.controller.alignBottom
    property bool isSideBar: root.controller.isSideBar

    property bool snapPlacement: false
    readonly property string placementKey: (root.controller.screen ? root.controller.screen.name : "") + "|" + alignRight + "|" + alignBottom + "|" + isSideBar
    function releaseSnap() { snapPlacement = false; }
    onPlacementKeyChanged: {
        snapPlacement = true;
        Qt.callLater(releaseSnap);
    }

    readonly property bool glidePlacement: isVisible && menuContainer.animProgress > 0.5 && !snapPlacement

    Behavior on targetX {
        enabled: root.glidePlacement
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    Behavior on targetY {
        enabled: root.glidePlacement
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    Connections {
        target: Shell.Config
        function onSettingsLoaded() { root.controller.hide(); }
    }

    readonly property string barStyle: Shell.SurfaceRegistry.barStyle

    onBarStyleChanged: {
        if (mountedReady) root.controller.hide();
    }

    readonly property bool isFill: Shell.SurfaceRegistry.isFillBar
    readonly property bool isSolid: Shell.SurfaceRegistry.isSolidBar || Shell.SurfaceRegistry.isFillBar
    readonly property real barHeight: s(Shell.SurfaceRegistry.barRawHeight)

    property real cornerRadius: {
        let raw = Shell.ThemeBackend.borderRadius;
        let threshold = s(32);
        let maxLimit = s(44);
        if (raw <= threshold) return Math.max(0, raw);
        let excess = raw - threshold;
        let range = maxLimit - threshold;
        return threshold + range * (1.0 - Math.exp(-excess / range));
    }

    property real menuMargin: isSolid ? 0 : s(16)

    readonly property bool hasBarSpan: (isSideBar ? bar.currentBarMaxY : bar.currentBarMaxX) > (isSideBar ? bar.currentBarMinY : bar.currentBarMinX)
    readonly property real spanStart: hasBarSpan ? (isSideBar ? bar.currentBarMinY : bar.currentBarMinX) : 0
    readonly property real spanEnd: hasBarSpan ? (isSideBar ? bar.currentBarMaxY : bar.currentBarMaxX) : (isSideBar ? height : width)

    function fitToBar(pos, len, lo, hi) {
        let extent = hi + len + lo;
        return Shell.SurfaceRegistry.fitToBar(pos, len, hasBarSpan ? spanStart : 0, hasBarSpan ? spanEnd : 0, extent, lo, barEndRadius, cornerRadius, isSolid);
    }

    property bool mountedReady: false
    Component.onCompleted: Qt.callLater(function() { root.mountedReady = true; })

    SpringProgress {
        id: reveal
        open: root.mountedReady && root.isVisible
        openDuration: 520
        closeDuration: 150
    }

    visible: reveal.active

    property real menuWidth: Math.max(s(220), Math.ceil(info.implicitWidth) + s(32))
    property real menuHeight: info.implicitHeight + s(28)

    Behavior on menuHeight {
        enabled: root.glidePlacement
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    property real clampedX: {
        let w = menuWidth;
        let x = 0;
        if (isSideBar) {
            if (alignRight) {
                let barEdge = (targetX > root.width / 2) ? targetX : (root.width - barHeight);
                x = isSolid ? (root.width - barHeight - w) : (barEdge - w - menuMargin);
            } else {
                let barEdge = (targetX > 0 && targetX < root.width / 2) ? targetX : barHeight;
                x = isSolid ? barHeight : (barEdge + menuMargin);
            }
        } else {
            x = targetX - (w / 2);
        }
        let edgeBound = (isSolid && !isSideBar) ? (cornerRadius + s(4)) : s(8);
        x = Math.max(edgeBound, Math.min(root.width - w - edgeBound, x));
        if (!isSideBar) x = fitToBar(x, w, edgeBound, root.width - w - edgeBound);
        return Math.round(x);
    }

    property real clampedY: {
        let h = menuHeight;
        let y = 0;
        if (isSideBar) {
            y = targetY - (h / 2);
        } else {
            if (alignBottom) {
                let barEdge = (targetY > root.height / 2) ? targetY : (root.height - barHeight);
                y = isSolid ? (root.height - barHeight - h) : (barEdge - h - menuMargin);
            } else {
                let barEdge = (targetY > 0 && targetY < root.height / 2) ? targetY : barHeight;
                y = isSolid ? barHeight : (barEdge + menuMargin);
            }
        }
        let edgeBound = (isSolid && isSideBar) ? (cornerRadius + s(4)) : s(8);
        y = Math.max(edgeBound, Math.min(root.height - h - edgeBound, y));
        if (isSideBar) y = fitToBar(y, h, edgeBound, root.height - h - edgeBound);
        return Math.round(y);
    }

    readonly property real barEndRadius: Math.min(isFill ? s(12) : Shell.ThemeBackend.borderRadius, barHeight / 2)

    readonly property bool startOnBar: (isSideBar ? clampedY : clampedX) >= spanStart + barEndRadius - 1
    readonly property bool endOnBar: (isSideBar ? clampedY + menuHeight : clampedX + menuWidth) <= spanEnd - barEndRadius + 1

    AttachedSurface {
        rects: menuContainer.animProgress > 0.001 ? [Shell.SurfaceRegistry.itemSurfaceRect(menuContainer, menuBox)] : []
        visible: rects.length > 0
        opacity: menuContainer.opacity
        kind: "dofus-wled"
        attachTo: root.isSolid ? ["bar"] : []
        publishShape: root.isSolid
        filletRadius: root.cornerRadius
    }

    Item {
        id: menuContainer

        readonly property real animProgress: reveal.value

        x: {
            if (root.isSolid) {
                if (root.isSideBar && root.alignRight) return root.clampedX + (root.menuWidth - width);
                return root.clampedX;
            }
            let slideOffset = root.s(14) * (1.0 - animProgress);
            if (root.isSideBar) return root.alignRight ? (root.clampedX + slideOffset) : (root.clampedX - slideOffset);
            return root.clampedX;
        }

        y: {
            if (root.isSolid) {
                if (!root.isSideBar && root.alignBottom) return root.clampedY + (root.menuHeight - height);
                return root.clampedY;
            }
            let slideOffset = root.s(14) * (1.0 - animProgress);
            if (!root.isSideBar) return root.alignBottom ? (root.clampedY + slideOffset) : (root.clampedY - slideOffset);
            return root.clampedY;
        }

        width: (root.isSolid && root.isSideBar) ? (root.menuWidth * animProgress) : root.menuWidth
        height: (root.isSolid && !root.isSideBar) ? (root.menuHeight * animProgress) : root.menuHeight

        opacity: root.isSolid ? ((root.isVisible || animProgress > 0.001) ? 1.0 : 0.0) : Math.max(0.0, Math.min(1.0, animProgress * 1.5))
        scale: !root.isSolid ? (0.92 + (0.08 * animProgress)) : 1.0

        transformOrigin: {
            if (root.isSideBar) return root.alignRight ? Item.Right : Item.Left;
            return root.alignBottom ? Item.Bottom : Item.Top;
        }

        Rectangle {
            id: menuBox
            anchors.fill: parent
            color: "transparent"
            radius: root.cornerRadius
            readonly property bool flatCorners: root.isSolid
            topLeftRadius: (flatCorners && root.startOnBar && (root.isSideBar ? !root.alignRight : !root.alignBottom)) ? 0 : root.cornerRadius
            topRightRadius: (flatCorners && (root.isSideBar ? root.startOnBar && root.alignRight : root.endOnBar && !root.alignBottom)) ? 0 : root.cornerRadius
            bottomLeftRadius: (flatCorners && (root.isSideBar ? root.endOnBar && !root.alignRight : root.startOnBar && root.alignBottom)) ? 0 : root.cornerRadius
            bottomRightRadius: (flatCorners && root.endOnBar && (root.isSideBar ? root.alignRight : root.alignBottom)) ? 0 : root.cornerRadius
            clip: true

            HoverHandler {
                onHoveredChanged: {
                    root.controller.menuHovered = hovered;
                    if (hovered) root.controller.cancelHide();
                    else root.controller.requestHide();
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clicked()
            }

            ColumnLayout {
                id: info

                x: root.s(16)
                y: root.s(14)
                width: root.menuWidth - root.s(32)
                spacing: root.s(8)

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.s(6)

                    PluginIcon {
                        text: "󰌵"
                        font.pixelSize: root.s(14)
                        color: root.main && root.main.anyOn
                            ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                            : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                    }

                    PluginText {
                        text: "WLED"
                        font.pixelSize: root.s(12)
                        font.bold: true
                        Layout.fillWidth: true
                    }

                    PluginText {
                        text: root.main && root.main.lamps.length > 0
                            ? root.main.lamps.filter(l => l.online && l.on).length + "/" + root.main.onlineCount
                            : "0"
                        font.pixelSize: root.s(11)
                        font.bold: true
                        color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
                    }
                }

                // Active sleep timer row
                RowLayout {
                    visible: root.main !== null && root.main.sleepRemainingSec > 0
                    Layout.fillWidth: true
                    spacing: root.s(6)

                    PluginIcon {
                        text: root.main && root.main.sleepPaused ? "󰏤" : "󰒲"
                        font.pixelSize: root.s(12)
                        color: root.main && root.main.sleepPaused
                            ? (root.plugin ? root.plugin.theme.peach : "#fab387")
                            : (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                    }

                    PluginText {
                        text: root.main && root.main.sleepPaused
                            ? (root.plugin ? root.plugin.t("timer_paused", "Timer paused") : "Timer paused")
                            : (root.plugin ? root.plugin.t("sleep_timer", "Sleep timer") : "Sleep timer")
                        font.pixelSize: root.s(11)
                        color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
                        Layout.fillWidth: true
                    }

                    PluginText {
                        text: root.main ? root.main.formatSleepTimer() : ""
                        font.pixelSize: root.s(11)
                        font.bold: true
                        color: root.main && root.main.sleepPaused
                            ? (root.plugin ? root.plugin.theme.peach : "#fab387")
                            : (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                    }
                }

                // Empty state
                PluginText {
                    visible: root.main === null || root.main.lamps.length === 0
                    Layout.fillWidth: true
                    text: root.plugin ? root.plugin.t("no_lamps_added", "No lamps added") : "No lamps added"
                    font.pixelSize: root.s(12)
                    color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
                }

                // Lamp summary rows
                Repeater {
                    model: root.main ? root.main.lampIps : []

                    RowLayout {
                        id: lampLine
                        required property string modelData
                        readonly property var lamp: root.main && root.main.lampMap[modelData] ? root.main.lampMap[modelData] : null

                        Layout.fillWidth: true
                        spacing: root.s(8)

                        Rectangle {
                            width: root.s(7)
                            height: width
                            radius: width / 2
                            color: {
                                if (!lampLine.lamp || !lampLine.lamp.online) return root.plugin ? root.plugin.theme.overlay1 : "#63695e";
                                if (!lampLine.lamp.on) return root.plugin ? root.plugin.theme.surface2 : "#4b5146";
                                return root.main ? root.main.rgbHex(lampLine.lamp.rgb) : "#c7d97e";
                            }
                        }

                        PluginText {
                            Layout.fillWidth: true
                            text: lampLine.lamp ? lampLine.lamp.name : lampLine.modelData
                            font.pixelSize: root.s(12)
                            font.bold: lampLine.lamp !== null && lampLine.lamp.online && lampLine.lamp.on
                            color: lampLine.lamp && lampLine.lamp.online && lampLine.lamp.on
                                ? (root.plugin ? root.plugin.theme.text : "#eef1ea")
                                : (root.plugin ? root.plugin.theme.subtext0 : "#9ca396")
                            elide: Text.ElideRight
                        }

                        PluginText {
                            text: {
                                if (!lampLine.lamp || !lampLine.lamp.online) return root.plugin ? root.plugin.t("offline", "Offline") : "Offline";
                                return lampLine.lamp.on ? lampLine.lamp.bri + "%" : (root.plugin ? root.plugin.t("off", "Off") : "Off");
                            }
                            font.pixelSize: root.s(12)
                            font.bold: lampLine.lamp !== null && lampLine.lamp.online && lampLine.lamp.on
                            color: lampLine.lamp && lampLine.lamp.online && lampLine.lamp.on
                                ? (root.plugin ? root.plugin.theme.text : "#eef1ea")
                                : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                        }
                    }
                }

                // Subtle divider + control hint
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: root.plugin ? Qt.alpha(root.plugin.theme.surface2, 0.45) : "#333830"
                }

                PluginText {
                    Layout.fillWidth: true
                    text: root.plugin ? root.plugin.t("hint_bar", "LMB — panel · RMB — all · Scroll — brightness") : "LMB — panel · RMB — all · Scroll — brightness"
                    font.pixelSize: root.s(10)
                    color: root.plugin ? root.plugin.theme.overlay1 : "#7b8275"
                }
            }
        }
    }
}
