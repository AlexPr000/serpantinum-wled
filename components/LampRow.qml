import QtQuick
import QtQuick.Layouts
import qs.sdk

Rectangle {
    id: root

    property var plugin: null
    property var main: null
    property string lampIp: ""
    property var lamp: null
    property bool expanded: false
    property int rowIndex: -1
    property int rowCount: 0

    readonly property real sf: plugin ? plugin.s(1) : 1
    readonly property color accent: plugin ? plugin.theme.mauve : "#c7d97e"
    readonly property color cardBg: plugin ? Qt.alpha(plugin.theme.surface0, 0.92) : "#272b24"
    readonly property color borderCol: expanded ? Qt.alpha(accent, 0.45) : (plugin ? Qt.alpha(plugin.theme.surface2, 0.5) : "#333830")
    readonly property color lampDotColor: {
        if (!lamp || !lamp.online) return plugin ? plugin.theme.overlay1 : "#63695e";
        if (!lamp.on) return plugin ? plugin.theme.surface2 : "#4b5146";
        return main ? main.rgbHex(lamp.rgb) : accent;
    }

    readonly property var swatches: [
        { rgb: [255, 214, 150], color: "#ffd696" },
        { rgb: [199, 217, 126], color: "#c7d97e" },
        { rgb: [88, 213, 229], color: "#58d5e5" },
        { rgb: [168, 140, 255], color: "#a88cff" }
    ]

    implicitHeight: innerCol.implicitHeight + Math.round(14 * sf)
    radius: Math.round(12 * sf)
    color: cardBg
    opacity: lamp && !lamp.online ? 0.65 : 1.0
    border.width: 1
    border.color: borderCol

    Behavior on border.color { ColorAnimation { duration: 130 } }
    Behavior on opacity { NumberAnimation { duration: 160 } }

    ColumnLayout {
        id: innerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Math.round(7 * root.sf)
        spacing: Math.round(6 * root.sf)

        // Compact single row: dot + name + slider + % + toggle
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(7 * root.sf)

            Rectangle {
                width: Math.round(7 * root.sf)
                height: width
                radius: width / 2
                color: root.lampDotColor
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.preferredWidth: Math.round(68 * root.sf)
                Layout.maximumWidth: Math.round(76 * root.sf)
                Layout.preferredHeight: Math.round(18 * root.sf)
                Layout.alignment: Qt.AlignVCenter

                PluginText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    text: root.lamp ? root.lamp.name : ""
                    font.pixelSize: Math.round(12 * root.sf)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    color: root.lamp && root.lamp.online && root.lamp.on
                        ? (root.plugin ? root.plugin.theme.text : "#eef1ea")
                        : (root.plugin ? root.plugin.theme.subtext0 : "#9ca396")
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.main && root.lamp) root.main.toggleExpanded(root.lamp.ip);
                    }
                }
            }

            SlimSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                scaleFactor: root.sf
                from: 1
                to: 100
                value: root.lamp && root.lamp.on ? Math.max(1, root.lamp.bri) : 1
                active: root.lamp ? (root.lamp.online && root.lamp.on) : false
                accentColor: root.accent
                trackColor: root.plugin ? root.plugin.theme.surface1 : "#32372f"
                thumbColor: root.plugin ? root.plugin.theme.text : "#eef4d6"
                thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                onValueMoved: val => {
                    if (root.main && root.lamp) root.main.setBrightness(root.lamp.ip, val);
                }
            }

            PluginText {
                Layout.preferredWidth: Math.round(28 * root.sf)
                horizontalAlignment: Text.AlignRight
                Layout.alignment: Qt.AlignVCenter
                text: root.lamp && root.lamp.online ? (root.lamp.on ? root.lamp.bri + "%" : "0%") : "—"
                font.pixelSize: Math.round(11 * root.sf)
                color: root.lamp && root.lamp.online && root.lamp.on
                    ? (root.plugin ? root.plugin.theme.subtext0 : "#cdd3c5")
                    : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
            }

            ToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                scaleFactor: root.sf
                checked: root.lamp ? root.lamp.on : false
                accentColor: root.accent
                offColor: root.plugin ? root.plugin.theme.surface1 : "#3a3f36"
                handleOnColor: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                handleOffColor: root.plugin ? root.plugin.theme.text : "#cfd5c8"
                onToggled: {
                    if (root.main && root.lamp) root.main.toggleLamp(root.lamp.ip);
                }
            }
        }

        // Expanded color + real WLED presets section
        ColumnLayout {
            visible: root.expanded && root.lamp !== null
            Layout.fillWidth: true
            spacing: Math.round(6 * root.sf)

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.plugin ? Qt.alpha(root.plugin.theme.surface2, 0.45) : "#333830"
            }

            // Hue slider + 4 quick swatches
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(7 * root.sf)

                SlimSlider {
                    Layout.fillWidth: true
                    scaleFactor: root.sf
                    hueMode: true
                    from: 0
                    to: 360
                    value: root.lamp ? root.lamp.hue : 72
                    thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                    onValueMoved: val => {
                        if (root.main && root.lamp) root.main.setHue(root.lamp.ip, val);
                    }
                }

                Row {
                    spacing: Math.round(4 * root.sf)
                    Layout.alignment: Qt.AlignVCenter

                    Repeater {
                        model: root.swatches

                        Rectangle {
                            required property var modelData
                            width: Math.round(13 * root.sf)
                            height: width
                            radius: width / 2
                            color: modelData.color
                            border.width: 1
                            border.color: Qt.alpha("#000000", 0.35)

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.main && root.lamp) root.main.setSwatchRgb(root.lamp.ip, modelData.rgb);
                                }
                            }
                        }
                    }
                }
            }

            // Real WLED presets row
            Flow {
                Layout.fillWidth: true
                spacing: Math.round(4 * root.sf)
                visible: root.lamp && root.lamp.presets && root.lamp.presets.length > 0

                Repeater {
                    model: root.lamp ? root.lamp.presets : []

                    Rectangle {
                        id: presetChip
                        required property var modelData
                        readonly property bool active: root.lamp !== null && root.lamp.presetId === modelData.id

                        height: Math.round(21 * root.sf)
                        width: Math.min(Math.round(92 * root.sf), presetLabel.implicitWidth + Math.round(14 * root.sf))
                        radius: Math.round(6 * root.sf)
                        color: active ? root.accent : (root.plugin ? root.plugin.theme.surface1 : "#2d322a")

                        PluginText {
                            id: presetLabel
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, Math.round(82 * root.sf))
                            text: presetChip.modelData.name
                            font.pixelSize: Math.round(11 * root.sf)
                            font.weight: presetChip.active ? Font.DemiBold : Font.Normal
                            color: presetChip.active
                                ? (root.plugin ? root.plugin.theme.crust : "#1a1d18")
                                : (root.plugin ? root.plugin.theme.subtext0 : "#b7beb0")
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.main && root.lamp) root.main.applyPreset(root.lamp.ip, presetChip.modelData.id);
                            }
                        }
                    }
                }
            }

            // Compact rename + reorder row (only visible when expanded)
            RowLayout {
                visible: root.main !== null && root.lamp !== null
                Layout.fillWidth: true
                spacing: Math.round(5 * root.sf)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(22 * root.sf)
                    radius: Math.round(6 * root.sf)
                    color: root.plugin ? Qt.alpha(root.plugin.theme.surface1, 0.85) : "#2d322a"
                    border.width: renameInput.activeFocus ? 1 : 0
                    border.color: root.accent

                    TextInput {
                        id: renameInput
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(7 * root.sf)
                        anchors.rightMargin: Math.round(7 * root.sf)
                        verticalAlignment: TextInput.AlignVCenter
                        font.pixelSize: Math.round(11 * root.sf)
                        color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                        selectionColor: root.accent
                        clip: true

                        onAccepted: {
                            if (root.main && root.lamp) root.main.renameLamp(root.lamp.ip, text);
                            focus = false;
                        }
                        Keys.onEscapePressed: {
                            text = root.lamp ? root.lamp.name : "";
                            focus = false;
                        }

                        Connections {
                            target: root
                            function onExpandedChanged() {
                                if (root.expanded && root.lamp) renameInput.text = root.lamp.name;
                            }
                        }
                        Component.onCompleted: if (root.lamp) text = root.lamp.name
                    }
                }

                Rectangle {
                    Layout.preferredWidth: Math.round(30 * root.sf)
                    Layout.preferredHeight: Math.round(22 * root.sf)
                    radius: Math.round(6 * root.sf)
                    color: root.accent

                    PluginText {
                        anchors.centerIn: parent
                        text: root.plugin ? root.plugin.t("save", "Save") : "Save"
                        font.pixelSize: Math.round(10 * root.sf)
                        font.bold: true
                        color: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.main && root.lamp) root.main.renameLamp(root.lamp.ip, renameInput.text);
                            renameInput.focus = false;
                        }
                    }
                }

                Rectangle {
                    visible: root.rowCount > 1
                    Layout.preferredWidth: Math.round(22 * root.sf)
                    Layout.preferredHeight: Math.round(22 * root.sf)
                    radius: Math.round(6 * root.sf)
                    color: root.plugin ? root.plugin.theme.surface1 : "#2d322a"
                    opacity: root.rowIndex > 0 ? 1.0 : 0.35

                    PluginIcon {
                        anchors.centerIn: parent
                        text: "󰁝"
                        font.pixelSize: Math.round(12 * root.sf)
                        color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.rowIndex > 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.main && root.lamp) root.main.moveLamp(root.lamp.ip, -1)
                    }
                }

                Rectangle {
                    visible: root.rowCount > 1
                    Layout.preferredWidth: Math.round(22 * root.sf)
                    Layout.preferredHeight: Math.round(22 * root.sf)
                    radius: Math.round(6 * root.sf)
                    color: root.plugin ? root.plugin.theme.surface1 : "#2d322a"
                    opacity: root.rowIndex >= 0 && root.rowIndex < root.rowCount - 1 ? 1.0 : 0.35

                    PluginIcon {
                        anchors.centerIn: parent
                        text: "󰁅"
                        font.pixelSize: Math.round(12 * root.sf)
                        color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.rowIndex >= 0 && root.rowIndex < root.rowCount - 1
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (root.main && root.lamp) root.main.moveLamp(root.lamp.ip, 1)
                    }
                }
            }

            // Footer row: IP / no presets + Apply to all + Hide/Remove
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.sf)

                PluginText {
                    Layout.fillWidth: true
                    text: {
                        if (!root.lamp) return "";
                        if (root.lamp.presetsLoaded && root.lamp.presets.length === 0) {
                            return root.lamp.ip + " · " + (root.plugin ? root.plugin.t("no_presets", "no presets") : "no presets");
                        }
                        return root.lamp.ip;
                    }
                    font.pixelSize: Math.round(10 * root.sf)
                    color: root.plugin ? root.plugin.theme.overlay1 : "#7b8275"
                    elide: Text.ElideRight
                }

                PluginText {
                    visible: root.main !== null && root.main.lamps.length > 1 && root.lamp !== null && root.lamp.online
                    text: root.plugin ? root.plugin.t("sync_all", "Apply to all") : "Apply to all"
                    font.pixelSize: Math.round(10 * root.sf)
                    color: root.accent

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.main && root.lamp) root.main.syncFromLamp(root.lamp.ip);
                        }
                    }
                }

                PluginText {
                    visible: root.lamp !== null
                    text: root.lamp && root.lamp.source === "manual"
                        ? (root.plugin ? root.plugin.t("remove", "Remove") : "Remove")
                        : (root.plugin ? root.plugin.t("hide", "Hide") : "Hide")
                    font.pixelSize: Math.round(10 * root.sf)
                    color: root.plugin ? root.plugin.theme.red : "#e57373"

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.main && root.lamp) root.main.removeLamp(root.lamp.ip);
                        }
                    }
                }
            }
        }
    }
}
