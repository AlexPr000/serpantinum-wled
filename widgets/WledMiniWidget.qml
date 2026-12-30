import QtQuick
import QtQuick.Layouts
import qs.sdk
import "../components"

Widget {
    id: root

    minWidth: 124
    minHeight: 112
    maxWidth: 340
    maxHeight: 240

    readonly property var main: plugin ? plugin.main : null
    readonly property real sf: plugin ? plugin.s(1) : 1

    // Automatically bound by Serpantinum to this desktop widget instance's unique ID
    property string widgetId: ""
    property string targetIp: ""

    function _loadTargetMap() {
        if (!plugin) return {};
        try {
            const raw = String(plugin.setting("miniTargets", "") || "");
            if (raw === "") return {};
            const parsed = JSON.parse(raw);
            return parsed && typeof parsed === "object" ? parsed : {};
        } catch (e) {
            return {};
        }
    }

    function _loadTarget() {
        if (!plugin || previewMode) return;
        const map = _loadTargetMap();
        if (widgetId !== "" && map[widgetId] !== undefined) {
            targetIp = String(map[widgetId] || "");
        } else {
            // Fallback to legacy single key if this instance hasn't been assigned yet
            targetIp = String(plugin.setting("miniTargetIp", "") || "");
        }
    }

    function _saveTarget(ip) {
        if (!plugin || previewMode) return;
        if (widgetId === "") {
            plugin.setSetting("miniTargetIp", ip);
            return;
        }
        const map = _loadTargetMap();
        map[widgetId] = ip;
        plugin.setSetting("miniTargets", JSON.stringify(map));
    }

    readonly property var targetLamp: (!previewMode && main && targetIp !== "" && main.lampMap[targetIp])
        ? main.lampMap[targetIp]
        : null
    readonly property bool singleMode: targetLamp !== null

    readonly property bool isOn: previewMode ? true : (singleMode ? (targetLamp.online && targetLamp.on) : (main ? main.anyOn : false))
    readonly property int pct: previewMode ? 85 : (singleMode ? targetLamp.bri : (main ? main.avgBrightness : 0))
    readonly property int onCount: previewMode ? 2 : (main ? main.lamps.filter(l => l.online && l.on).length : 0)
    readonly property int totalCount: previewMode ? 3 : (main ? main.onlineCount : 0)
    readonly property string badgeText: previewMode ? "WLED" : (singleMode ? targetLamp.name : (plugin ? plugin.t("all", "All") : "All"))
    readonly property string subText: {
        if (previewMode) return (plugin ? plugin.t("online_count", "{on}/{total} online") : "{on}/{total} online").replace("{on}", "2").replace("{total}", "3");
        if (singleMode) {
            if (!targetLamp.online) return plugin ? plugin.t("offline", "Offline") : "Offline";
            return targetLamp.on
                ? (plugin ? plugin.t("lamp_on", "Turned on") : "Turned on")
                : (plugin ? plugin.t("lamp_off", "Turned off") : "Turned off");
        }
        if (main && main.sleepRemainingSec > 0) return (plugin ? plugin.t("sleep_prefix", "Sleep ") : "Sleep ") + main.formatSleepTimer();
        return (plugin ? plugin.t("online_count", "{on}/{total} online") : "{on}/{total} online")
            .replace("{on}", String(onCount))
            .replace("{total}", String(totalCount));
    }

    // System accent for active tile fill + real lamp color dot inside the badge
    readonly property color systemAccent: plugin ? plugin.theme.mauve : "#c7d97e"
    readonly property color lampColor: {
        if (!isOn) return plugin ? plugin.theme.overlay1 : "#737a6e";
        if (singleMode && main) return main.rgbHex(targetLamp.rgb);
        if (!previewMode && main) {
            const firstOn = main.lamps.find(l => l.online && l.on);
            if (firstOn) return main.rgbHex(firstOn.rgb);
        }
        return systemAccent;
    }

    readonly property real surfaceLuma: 0.299 * systemAccent.r + 0.587 * systemAccent.g + 0.114 * systemAccent.b
    readonly property bool lightSurface: isOn && surfaceLuma > 0.52
    readonly property color fgPrimary: isOn
        ? (lightSurface ? "#181a15" : "#f7f9f5")
        : (plugin ? plugin.theme.subtext0 : "#9ca396")
    readonly property color fgSecondary: isOn
        ? (lightSurface ? Qt.alpha("#181a15", 0.68) : Qt.alpha("#f7f9f5", 0.76))
        : (plugin ? plugin.theme.overlay1 : "#737a6e")
    readonly property color chipBg: isOn
        ? (lightSurface ? Qt.alpha("#000000", 0.12) : Qt.alpha("#000000", 0.24))
        : (plugin ? Qt.alpha(plugin.theme.surface1, 0.75) : "#2d322a")
    readonly property color iconBadgeBg: isOn
        ? (lightSurface ? Qt.alpha("#000000", 0.14) : Qt.alpha("#ffffff", 0.22))
        : (plugin ? Qt.alpha(plugin.theme.surface0, 0.75) : "#272b24")

    function cycleTarget() {
        if (!main || main.lampIps.length === 0) {
            targetIp = "";
            _saveTarget("");
            return;
        }
        const choices = [""].concat(main.lampIps);
        const idx = choices.indexOf(targetIp);
        const next = choices[(idx + 1) % choices.length];
        targetIp = next;
        _saveTarget(next);
    }

    onWidgetIdChanged: _loadTarget()
    onPluginChanged: _loadTarget()

    Component.onCompleted: {
        _loadTarget();
        if (!previewMode && main) main.faces++;
    }
    Component.onDestruction: {
        if (!previewMode && main) main.faces--;
    }

    Connections {
        target: root.plugin
        ignoreUnknownSignals: true
        function onSettingsChanged() { root._loadTarget(); }
    }

    // Semi-transparent native card underneath (matches ОЗУ/Темп/ЦП/Погода opacity)
    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? Qt.alpha(root.plugin.theme.base, 0.78) : Qt.rgba(0.11, 0.12, 0.10, 0.78)
    }

    // Active smart-home fill smoothly fades in when ON
    Rectangle {
        anchors.fill: parent
        radius: root.plugin ? root.plugin.theme.borderRadius : Math.round(16 * root.sf)
        color: root.systemAccent
        opacity: root.isOn ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 190; easing.type: Easing.OutCubic } }
    }

    Item {
        anchors.fill: parent

        // Main tile click / wheel area (toggles lamp or all lamps)
        MouseArea {
            anchors.fill: parent
            enabled: !root.editing && !root.previewMode
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (!root.main) return;
                if (mouse.button === Qt.RightButton) {
                    root.plugin.popups.toggle("wled");
                    return;
                }
                if (root.singleMode) root.main.toggleLamp(root.targetIp);
                else root.main.toggleAll();
            }
            onWheel: wheel => {
                if (!root.main) return;
                if (root.singleMode && root.targetLamp) {
                    const step = wheel.angleDelta.y > 0 ? root.main.scrollStep : -root.main.scrollStep;
                    root.main.setBrightness(root.targetIp, Math.max(1, Math.min(100, root.targetLamp.bri + step)));
                } else {
                    root.main.adjustAllBrightness(wheel.angleDelta.y);
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(12 * root.sf)
            anchors.rightMargin: Math.round(12 * root.sf)
            anchors.topMargin: Math.round(11 * root.sf)
            anchors.bottomMargin: Math.round(10 * root.sf)
            spacing: Math.round(4 * root.sf)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.sf)

                Rectangle {
                    width: Math.round(30 * root.sf)
                    height: width
                    radius: width / 2
                    color: root.iconBadgeBg

                    Behavior on color { ColorAnimation { duration: 180 } }

                    PluginIcon {
                        id: bulb
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -Math.round(0.5 * root.sf)
                        text: "󰌵"
                        font.pixelSize: Math.round(17 * root.sf)
                        color: root.isOn ? root.fgPrimary : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                    }

                    Rectangle {
                        visible: !root.isOn
                        anchors.centerIn: bulb
                        width: Math.round(15 * root.sf)
                        height: Math.max(1.5, Math.round(1.8 * root.sf))
                        radius: height / 2
                        rotation: -45
                        color: root.plugin ? root.plugin.theme.overlay1 : "#737a6e"
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.maximumWidth: Math.round(116 * root.sf)
                    Layout.preferredHeight: Math.round(21 * root.sf)
                    Layout.preferredWidth: Math.min(Math.round(116 * root.sf), badgeLabel.implicitWidth + Math.round(12 * root.sf))
                    radius: height / 2
                    color: root.chipBg

                    RowLayout {
                        id: badgeLabel
                        anchors.centerIn: parent
                        spacing: Math.round(4 * root.sf)

                        Rectangle {
                            visible: root.isOn
                            width: Math.round(6 * root.sf)
                            height: width
                            radius: width / 2
                            color: root.lampColor
                            border.width: 1
                            border.color: Qt.alpha("#000000", 0.28)
                        }

                        PluginText {
                            Layout.maximumWidth: Math.round(86 * root.sf)
                            text: root.badgeText
                            font.pixelSize: Math.round(10 * root.sf)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            color: root.fgPrimary
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.editing && !root.previewMode
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cycleTarget()
                    }
                }
            }

            Item { Layout.fillHeight: true }

            PluginText {
                text: root.isOn ? root.pct + "%" : (root.plugin ? root.plugin.t("off", "Off") : "Off")
                font.pixelSize: Math.round(24 * root.sf)
                font.bold: true
                color: root.fgPrimary
            }

            PluginText {
                Layout.fillWidth: true
                text: root.subText
                font.pixelSize: Math.round(11 * root.sf)
                font.weight: root.isOn ? Font.Medium : Font.Normal
                elide: Text.ElideRight
                color: root.fgSecondary
            }

            // Interactive brightness slider right on the mini card
            SlimSlider {
                Layout.fillWidth: true
                Layout.topMargin: Math.round(2 * root.sf)
                scaleFactor: root.sf
                from: 1
                to: 100
                value: root.isOn ? Math.max(1, root.pct) : 1
                active: root.isOn
                accentColor: root.isOn
                    ? (root.lightSurface ? Qt.alpha("#181a15", 0.65) : Qt.alpha("#ffffff", 0.8))
                    : (root.plugin ? root.plugin.theme.surface2 : "#4b5146")
                trackColor: root.isOn
                    ? (root.lightSurface ? Qt.alpha("#000000", 0.16) : Qt.alpha("#000000", 0.28))
                    : (root.plugin ? Qt.alpha(root.plugin.theme.surface1, 0.7) : "#2f342c")
                thumbColor: root.isOn
                    ? (root.lightSurface ? "#181a15" : "#f7f9f5")
                    : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                thumbBorderColor: root.isOn
                    ? root.systemAccent
                    : (root.plugin ? root.plugin.theme.base : "#1c1f1a")
                onValueMoved: val => {
                    if (root.previewMode || !root.main) return;
                    if (root.singleMode) root.main.setBrightness(root.targetIp, val);
                    else root.main.setAllBrightness(val);
                }
            }
        }
    }
}
