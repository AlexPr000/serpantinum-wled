import QtQuick
import QtQuick.Layouts
import qs.sdk
import "components"

Popup {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property real sf: plugin ? plugin.s(1) : 1
    property bool showAddForm: false
    property real intro: 0
    property var exitCallback: null

    function startExit(done) {
        exitCallback = done;
        introAnim.stop();
        exitAnim.restart();
    }

    function finishExit() {
        if (exitCallback) exitCallback();
        if (visible) introAnim.restart();
    }

    onVisibleChanged: {
        introAnim.stop();
        exitAnim.stop();
        intro = 0;
        if (!visible) showAddForm = false;
        if (visible) introAnim.restart();
    }

    Binding {
        target: root.main
        property: "popupShown"
        value: root.shown
        when: root.main !== null
    }

    NumberAnimation {
        id: introAnim
        target: root
        property: "intro"
        to: 1
        duration: 240
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: exitAnim
        NumberAnimation {
            target: root
            property: "intro"
            to: 0
            duration: 140
            easing.type: Easing.InCubic
        }
        ScriptAction { script: root.finishExit() }
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
        opacity: root.intro
        scale: 0.96 + 0.04 * root.intro
        transform: Translate { y: Math.round(10 * root.sf) * (1 - root.intro) }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * root.sf)
            spacing: Math.round(7 * root.sf)

            // Compact header
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.sf)

                PluginIcon {
                    text: "󰌵"
                    font.pixelSize: Math.round(15 * root.sf)
                    color: root.main && root.main.anyOn
                        ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                        : (root.plugin ? root.plugin.theme.subtext0 : "#a9b0a1")
                }

                PluginText {
                    text: "WLED"
                    font.pixelSize: Math.round(14 * root.sf)
                    font.bold: true
                    color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                }

                Item { Layout.fillWidth: true }

                PluginIconButton {
                    size: Math.round(24 * root.sf)
                    iconFontSize: Math.round(13 * root.sf)
                    icon: root.main && root.main.discovering ? "󰑐" : "󰑓"
                    accentColor: root.plugin ? root.plugin.theme.surface1 : "#2d322a"
                    onClicked: {
                        if (!root.main) return;
                        root.main.refreshAll();
                        root.main.discoverMdns();
                    }
                }

                PluginIconButton {
                    size: Math.round(24 * root.sf)
                    iconFontSize: Math.round(13 * root.sf)
                    icon: root.showAddForm ? "󰅖" : "󰐕"
                    accentColor: root.showAddForm
                        ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                        : (root.plugin ? root.plugin.theme.surface1 : "#2d322a")
                    onClicked: {
                        root.showAddForm = !root.showAddForm;
                        if (root.showAddForm) ipInput.forceActiveFocus();
                    }
                }

                ToggleSwitch {
                    scaleFactor: root.sf
                    checked: root.main ? root.main.anyOn : false
                    accentColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                    offColor: root.plugin ? root.plugin.theme.surface1 : "#3a3f36"
                    handleOnColor: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                    handleOffColor: root.plugin ? root.plugin.theme.text : "#cfd5c8"
                    onToggled: if (root.main) root.main.toggleAll()
                }
            }

            // Mini inline "+ IP" add row
            RowLayout {
                visible: root.showAddForm
                Layout.fillWidth: true
                spacing: Math.round(6 * root.sf)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(28 * root.sf)
                    radius: Math.round(8 * root.sf)
                    color: root.plugin ? root.plugin.theme.surface0 : "#272b24"
                    border.width: 1
                    border.color: ipInput.activeFocus
                        ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                        : (root.plugin ? Qt.alpha(root.plugin.theme.surface2, 0.7) : "#3b4037")

                    TextInput {
                        id: ipInput
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.sf)
                        anchors.rightMargin: Math.round(8 * root.sf)
                        verticalAlignment: TextInput.AlignVCenter
                        font.pixelSize: Math.round(12 * root.sf)
                        color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                        selectionColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                        clip: true

                        onAccepted: {
                            if (root.main && root.main.addManualLamp(text)) {
                                text = "";
                                root.showAddForm = false;
                            }
                        }
                        Keys.onEscapePressed: root.showAddForm = false

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: ipInput.text === ""
                            text: root.plugin ? root.plugin.t("input_placeholder", "192.168.1.50:Strip") : "192.168.1.50:Strip"
                            font.pixelSize: Math.round(11 * root.sf)
                            color: root.plugin ? root.plugin.theme.overlay1 : "#7b8275"
                        }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: Math.round(28 * root.sf)
                    Layout.preferredWidth: Math.round(44 * root.sf)
                    radius: Math.round(8 * root.sf)
                    color: root.plugin ? root.plugin.theme.mauve : "#c7d97e"

                    PluginText {
                        anchors.centerIn: parent
                        text: root.plugin ? root.plugin.t("ok", "OK") : "OK"
                        font.pixelSize: Math.round(12 * root.sf)
                        font.bold: true
                        color: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.main && root.main.addManualLamp(ipInput.text)) {
                                ipInput.text = "";
                                root.showAddForm = false;
                            }
                        }
                    }
                }
            }

            // Master brightness slider for all lamps
            RowLayout {
                visible: root.main !== null && root.main.lamps.length > 1
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(4 * root.sf)
                Layout.rightMargin: Math.round(4 * root.sf)
                spacing: Math.round(7 * root.sf)

                PluginIcon {
                    text: "󰃠"
                    font.pixelSize: Math.round(13 * root.sf)
                    color: root.main && root.main.anyOn
                        ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                        : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                    Layout.alignment: Qt.AlignVCenter
                }

                SlimSlider {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    scaleFactor: root.sf
                    from: 1
                    to: 100
                    value: root.main && root.main.anyOn ? Math.max(1, root.main.masterBri) : 1
                    active: root.main !== null && root.main.anyOn
                    accentColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                    trackColor: root.plugin ? root.plugin.theme.surface1 : "#32372f"
                    thumbColor: root.plugin ? root.plugin.theme.text : "#eef4d6"
                    thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                    onValueMoved: val => {
                        if (root.main) root.main.setAllBrightness(val);
                    }
                }

                PluginText {
                    Layout.preferredWidth: Math.round(32 * root.sf)
                    horizontalAlignment: Text.AlignRight
                    text: root.main && root.main.anyOn ? root.main.masterBri + "%" : "0%"
                    font.pixelSize: Math.round(11 * root.sf)
                    font.bold: true
                    color: root.plugin ? root.plugin.theme.subtext0 : "#cdd3c5"
                }
            }

            // Network permission notice
            Rectangle {
                visible: root.main !== null && !root.main.allowedNetwork
                Layout.fillWidth: true
                Layout.preferredHeight: permText.implicitHeight + Math.round(14 * root.sf)
                radius: Math.round(10 * root.sf)
                color: root.plugin ? Qt.alpha(root.plugin.theme.red, 0.14) : "#3a2525"
                border.width: 1
                border.color: root.plugin ? Qt.alpha(root.plugin.theme.red, 0.4) : "#7a4040"

                PluginText {
                    id: permText
                    anchors.fill: parent
                    anchors.margins: Math.round(7 * root.sf)
                    text: root.plugin ? root.plugin.t("network_needed", "Enable the \"network\" permission in plugin settings to reach WLED lamps.") : "Enable network permission"
                    font.pixelSize: Math.round(11 * root.sf)
                    wrapMode: Text.Wrap
                    color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                }
            }

            // Lamp list
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.main !== null && root.main.lamps.length > 0
                clip: true
                contentWidth: width
                contentHeight: lampListCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: lampListCol
                    width: parent.width
                    spacing: Math.round(6 * root.sf)

                    Repeater {
                        model: root.main ? root.main.lampIps : []

                        LampRow {
                            required property string modelData
                            required property int index
                            width: lampListCol.width
                            plugin: root.plugin
                            main: root.main
                            lampIp: modelData
                            lamp: root.main && root.main.lampMap[modelData] ? root.main.lampMap[modelData] : null
                            expanded: root.main !== null && root.main.expandedIp === modelData
                            rowIndex: index
                            rowCount: root.main ? root.main.lampIps.length : 0
                        }
                    }
                }
            }

            // Empty state
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.main !== null && root.main.allowedNetwork && root.main.lamps.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - Math.round(16 * root.sf)
                    spacing: Math.round(8 * root.sf)

                    PluginText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.main && root.main.discovering
                            ? (root.plugin ? root.plugin.t("searching", "Searching for WLED lamps…") : "Searching…")
                            : (root.plugin ? root.plugin.t("no_lamps", "No WLED lamps found") : "No WLED lamps found")
                        font.pixelSize: Math.round(13 * root.sf)
                        font.bold: true
                        color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                    }

                    PluginText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.main && root.main.lastError !== ""
                            ? root.main.lastError
                            : (root.plugin ? root.plugin.t("no_lamps_hint", "Press \"+\" above to add an IP, or run mDNS discovery.") : "Press \"+\" to add an IP.")
                        font.pixelSize: Math.round(11 * root.sf)
                        wrapMode: Text.Wrap
                        color: root.main && root.main.lastError !== ""
                            ? (root.plugin ? root.plugin.theme.peach : "#fab387")
                            : (root.plugin ? root.plugin.theme.subtext0 : "#9ca396")
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredHeight: Math.round(28 * root.sf)
                        Layout.preferredWidth: Math.round(132 * root.sf)
                        radius: Math.round(8 * root.sf)
                        color: root.plugin ? root.plugin.theme.mauve : "#c7d97e"

                        PluginText {
                            anchors.centerIn: parent
                            text: root.plugin ? root.plugin.t("discover", "Find on network") : "Find on network"
                            font.pixelSize: Math.round(12 * root.sf)
                            font.bold: true
                            color: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.main) root.main.discoverMdns()
                        }
                    }
                }
            }

            // Restore hidden mDNS lamps link when any are hidden
            PluginText {
                visible: root.main !== null && root.main.hiddenIps.length > 0
                Layout.alignment: Qt.AlignHCenter
                text: (root.plugin ? root.plugin.t("restore_hidden", "Show hidden ({n})") : "Show hidden ({n})")
                    .replace("{n}", String(root.main ? root.main.hiddenIps.length : 0))
                font.pixelSize: Math.round(10 * root.sf)
                color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.main) root.main.restoreHiddenLamps()
                }
            }

            // Sleep timer bar
            SleepTimerBar {
                Layout.fillWidth: true
                plugin: root.plugin
                main: root.main
            }
        }
    }
}
