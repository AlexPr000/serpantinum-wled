import QtQuick
import QtQuick.Layouts
import qs.sdk
import "../components"

Widget {
    id: root

    minWidth: 230
    minHeight: 158
    maxWidth: 480
    maxHeight: 260

    readonly property var main: plugin ? plugin.main : null
    readonly property real sf: plugin ? plugin.s(1) : 1
    readonly property bool anyOn: previewMode ? true : (main ? main.anyOn : false)
    readonly property int pct: previewMode ? 80 : (main ? main.masterBri : 0)
    readonly property int onCount: previewMode ? 3 : (main ? main.lamps.filter(l => l.online && l.on).length : 0)
    readonly property int totalCount: previewMode ? 5 : (main ? main.onlineCount : 0)
    readonly property int activeHue: {
        if (previewMode) return 72;
        if (main) {
            const first = main.lamps.find(l => l.online && l.on);
            if (first) return first.hue;
        }
        return 72;
    }
    readonly property color systemAccent: plugin ? plugin.theme.mauve : "#c7d97e"
    readonly property color lampColor: {
        if (!anyOn) return plugin ? plugin.theme.overlay1 : "#737a6e";
        if (!previewMode && main) {
            const first = main.lamps.find(l => l.online && l.on);
            if (first) return main.rgbHex(first.rgb);
        }
        return systemAccent;
    }

    readonly property var quickColors: [
        { rgb: [255, 200, 130], hex: "#ffc882" },
        { rgb: [245, 245, 250], hex: "#f5f5fa" },
        { rgb: [255, 140, 55],  hex: "#ff8c37" },
        { rgb: [199, 217, 126], hex: "#c7d97e" },
        { rgb: [88, 213, 229],  hex: "#58d5e5" },
        { rgb: [168, 125, 255], hex: "#a87dff" }
    ]

    function applyColorAll(rgb) {
        if (!main) return;
        main.setAllColor(rgb, false);
    }

    Component.onCompleted: {
        if (!previewMode && main) main.faces++;
    }
    Component.onDestruction: {
        if (!previewMode && main) main.faces--;
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? Qt.alpha(root.plugin.theme.base, 0.78) : Qt.rgba(0.11, 0.12, 0.10, 0.78)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * root.sf)
            spacing: Math.round(8 * root.sf)

            // Header matching WledMiniWidget + native Serpantinum widgets
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.sf)

                Rectangle {
                    width: Math.round(28 * root.sf)
                    height: width
                    radius: width / 2
                    Layout.alignment: Qt.AlignVCenter
                    color: root.anyOn
                        ? root.systemAccent
                        : (root.plugin ? Qt.alpha(root.plugin.theme.surface0, 0.8) : "#272b24")

                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    PluginIcon {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -Math.round(0.5 * root.sf)
                        text: "󰏘"
                        font.pixelSize: Math.round(15 * root.sf)
                        color: root.anyOn
                            ? (root.plugin ? root.plugin.theme.crust : "#181a15")
                            : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    RowLayout {
                        spacing: Math.round(5 * root.sf)

                        PluginText {
                            text: root.plugin ? root.plugin.t("all_lamps", "All Lamps") : "All Lamps"
                            font.pixelSize: Math.round(13 * root.sf)
                            font.bold: true
                            color: root.anyOn
                                ? (root.plugin ? root.plugin.theme.text : "#eef1ea")
                                : (root.plugin ? root.plugin.theme.subtext0 : "#9ca396")
                        }

                        Rectangle {
                            visible: root.anyOn
                            width: Math.round(7 * root.sf)
                            height: width
                            radius: width / 2
                            color: root.lampColor
                            border.width: 1
                            border.color: Qt.alpha("#000000", 0.3)
                        }
                    }

                    PluginText {
                        text: root.anyOn
                            ? (root.plugin ? root.plugin.t("on_count", "{pct}% · {on}/{total} on") : "{pct}% · {on}/{total} on")
                                .replace("{pct}", String(root.pct))
                                .replace("{on}", String(root.onCount))
                                .replace("{total}", String(root.totalCount))
                            : (root.plugin ? root.plugin.t("off", "Off") : "Off")
                        font.pixelSize: Math.round(10 * root.sf)
                        color: root.plugin ? root.plugin.theme.overlay1 : "#7b8275"
                    }
                }

                ToggleSwitch {
                    Layout.alignment: Qt.AlignVCenter
                    scaleFactor: root.sf
                    checked: root.anyOn
                    accentColor: root.systemAccent
                    offColor: root.plugin ? root.plugin.theme.surface1 : "#3a3f36"
                    handleOnColor: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                    handleOffColor: root.plugin ? root.plugin.theme.text : "#cfd5c8"
                    onToggled: if (!root.previewMode && root.main) root.main.toggleAll()
                }
            }

            // Inner controls container: Brightness + Hue + Quick Swatches
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(10 * root.sf)
                color: root.plugin ? Qt.alpha(root.plugin.theme.surface0, 0.58) : "#252922"
                border.width: 1
                border.color: root.plugin ? Qt.alpha(root.plugin.theme.surface2, 0.32) : "#333830"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * root.sf)
                    anchors.rightMargin: Math.round(10 * root.sf)
                    anchors.topMargin: Math.round(8 * root.sf)
                    anchors.bottomMargin: Math.round(8 * root.sf)
                    spacing: Math.round(7 * root.sf)

                    // Master brightness with icon & %
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * root.sf)

                        PluginIcon {
                            text: "󰃠"
                            font.pixelSize: Math.round(13 * root.sf)
                            color: root.anyOn ? root.systemAccent : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                            Layout.alignment: Qt.AlignVCenter
                        }

                        SlimSlider {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            scaleFactor: root.sf
                            from: 1
                            to: 100
                            value: root.anyOn ? Math.max(1, root.pct) : 1
                            active: root.anyOn
                            accentColor: root.systemAccent
                            trackColor: root.plugin ? root.plugin.theme.surface1 : "#32372f"
                            thumbColor: root.plugin ? root.plugin.theme.text : "#eef4d6"
                            thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                            onValueMoved: val => {
                                if (!root.previewMode && root.main) root.main.setAllBrightness(val);
                            }
                        }

                        PluginText {
                            Layout.preferredWidth: Math.round(32 * root.sf)
                            horizontalAlignment: Text.AlignRight
                            text: root.anyOn ? root.pct + "%" : "0%"
                            font.pixelSize: Math.round(11 * root.sf)
                            color: root.plugin ? root.plugin.theme.subtext0 : "#cdd3c5"
                        }
                    }

                    // Master Hue slider
                    SlimSlider {
                        Layout.fillWidth: true
                        scaleFactor: root.sf
                        hueMode: true
                        from: 0
                        to: 360
                        value: root.activeHue
                        thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                        onValueMoved: val => {
                            if (!root.previewMode && root.main) root.main.setAllHue(val);
                        }
                    }

                    // Quick 1-tap color swatches
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * root.sf)

                        Repeater {
                            model: root.quickColors

                            Rectangle {
                                id: sw
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(20 * root.sf)
                                radius: Math.round(6 * root.sf)
                                color: sw.modelData.hex
                                border.width: 1
                                border.color: Qt.alpha("#000000", 0.25)

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !root.editing && !root.previewMode
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyColorAll(sw.modelData.rgb)
                                }
                            }
                        }
                    }
                }
            }

            // Sleep timer bar
            SleepTimerBar {
                Layout.fillWidth: true
                plugin: root.plugin
                main: root.main
                previewMode: root.previewMode
                editing: root.editing
            }
        }
    }
}
