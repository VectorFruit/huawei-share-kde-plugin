// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "js/i18n.js" as I18n
import "js/util.js" as Util

Item {
    id: full
    implicitWidth: Kirigami.Units.gridUnit * 22
    implicitHeight: Kirigami.Units.gridUnit * 30

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.smallSpacing

        // ---- header ----
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: Qt.resolvedUrl("../icons/huawei-share.svg")
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Kirigami.Heading {
                    level: 3
                    text: I18n.tr("appTitle")
                }
                PC3.Label {
                    Layout.fillWidth: true
                    text: root.statusText
                    elide: Text.ElideRight
                    opacity: 0.7
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }

        // ---- service problems ----
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: !root.connected
            type: Kirigami.MessageType.Error
            text: I18n.tr("serviceNotRunning") + "\n" + I18n.tr("serviceHint") + "\n" + I18n.tr("serviceCmd")
            actions: [
                Kirigami.Action {
                    text: I18n.tr("retry")
                    icon.name: "view-refresh"
                    onTriggered: root.retryService()
                }
            ]
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.connected && !root.versionOk
            type: Kirigami.MessageType.Error
            text: I18n.tr("versionMismatch") + "\n" + I18n.tr("versionNeed", root.expectedApiVersion, root.apiVersion, root.serviceVersion) + "\n" + I18n.tr("versionDisabled")
        }

        // ---- presence ----
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            visible: root.connected

            PC3.RadioButton {
                Layout.fillWidth: true
                enabled: root.canAct
                text: root.state && root.state.presence === "everyone" && root.state.remaining_seconds > 0
                    ? I18n.tr("everyoneRemaining", Util.formatRemaining(root.state.remaining_seconds))
                    : I18n.tr("modeEveryone", root.cfgEveryoneMinutes)
                checked: root.state && root.state.presence === "everyone"
                onToggled: if (checked) root.setPresence("everyone")
            }
            PC3.RadioButton {
                Layout.fillWidth: true
                enabled: root.canAct
                text: I18n.tr("modeTrusted")
                checked: root.state && root.state.presence === "trusted"
                onToggled: if (checked) root.setPresence("trusted")
            }
            PC3.RadioButton {
                Layout.fillWidth: true
                enabled: root.canAct
                text: I18n.tr("modeHidden")
                checked: root.state && root.state.presence === "hidden"
                onToggled: if (checked) root.setPresence("hidden")
            }
        }

        Kirigami.Separator { Layout.fillWidth: true; visible: root.connected }

        // ---- send actions ----
        RowLayout {
            Layout.fillWidth: true
            visible: root.connected
            spacing: Kirigami.Units.smallSpacing

            PC3.Button {
                Layout.fillWidth: true
                enabled: root.canAct
                text: I18n.tr("sendFiles")
                icon.name: "document-send"
                onClicked: fileDialog.open()
            }
            PC3.Button {
                Layout.fillWidth: true
                enabled: root.canAct
                text: I18n.tr("sendFolder")
                icon.name: "folder-send"
                onClicked: sendFolderDialog.open()
            }
        }

        // ---- receive folder ----
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.connected
            spacing: 0

            PC3.Label {
                text: I18n.tr("receiveFolder")
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PC3.Label {
                    Layout.fillWidth: true
                    text: root.state ? root.state.receive_folder : ""
                    elide: Text.ElideMiddle
                }
                PC3.ToolButton {
                    enabled: root.canAct
                    text: I18n.tr("change")
                    icon.name: "folder-open"
                    onClicked: receiveFolderDialog.open()
                }
            }
            PC3.Label {
                Layout.fillWidth: true
                visible: root.state && root.state.receive_folder_error !== ""
                text: root.state && root.state.receive_folder_error ? I18n.tr("folderError", root.state.receive_folder_error) : ""
                color: Kirigami.Theme.negativeTextColor
                wrapMode: Text.Wrap
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }

        // ---- network interface ----
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.connected
            spacing: 0

            PC3.Label {
                text: I18n.tr("networkInterface")
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            PC3.ComboBox {
                id: interfaceCombo
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                implicitWidth: 0
                implicitHeight: 0
                enabled: root.canAct && !root.interfaceBusy
                model: root.interfaceModel
                textRole: "label"
                currentIndex: root.interfaceIndex
                onActivated: function(index) {
                    if (root.interfaceBusy || index < 0)
                        return
                    var item = root.interfaceModel[index]
                    if (item && item.value !== (root.interfaceConfigured || ""))
                        root.setInterface(item.value)
                }
                PC3.ToolTip.visible: hovered
                PC3.ToolTip.text: I18n.tr("interfaceApplyHint")
            }
            Connections {
                target: root
                function onInterfaceIndexChanged() {
                    if (interfaceCombo.currentIndex !== root.interfaceIndex)
                        interfaceCombo.currentIndex = root.interfaceIndex
                }
                function onInterfaceBusyChanged() {
                    if (!root.interfaceBusy)
                        interfaceCombo.currentIndex = root.interfaceIndex
                }
            }
        }

        PC3.Switch {
            Layout.fillWidth: true
            visible: root.connected
            enabled: root.canAct
            text: I18n.tr("sendAsFile")
            checked: root.cfgSendAsFile
            onToggled: Plasmoid.configuration.sendAsFile = checked

            PC3.ToolTip.visible: hovered
            PC3.ToolTip.text: I18n.tr("sendAsFileHint")
        }

        Kirigami.Separator { Layout.fillWidth: true; visible: root.connected }

        // ---- trusted devices ----
        RowLayout {
            Layout.fillWidth: true
            visible: root.connected

            PC3.Label {
                Layout.fillWidth: true
                text: I18n.tr("trustedDevices") + (root.state ? " (" + root.state.trusted_count + ")" : "")
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            PC3.ToolButton {
                enabled: root.canAct && root.trustedList.length > 0
                text: root.clearArmed ? I18n.tr("clearConfirm") : I18n.tr("clearAll")
                icon.name: root.clearArmed ? "dialog-warning" : "edit-clear-all"
                onClicked: {
                    if (root.clearArmed) {
                        root.clearArmed = false
                        clearDisarmTimer.stop()
                        root.clearTrusted()
                    } else {
                        root.clearArmed = true
                        clearDisarmTimer.restart()
                    }
                }
            }
        }

        PC3.ScrollView {
            id: trustedScroll
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(Math.max(root.trustedList.length, 1) * Kirigami.Units.gridUnit * 2.4, Kirigami.Units.gridUnit * 8)
            visible: root.connected
            contentWidth: availableWidth
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            ColumnLayout {
                id: trustedColumn
                width: trustedScroll.availableWidth
                spacing: 0

                PC3.Label {
                    Layout.fillWidth: true
                    visible: root.trustedList.length === 0
                    text: I18n.tr("trustedEmpty")
                    wrapMode: Text.Wrap
                    opacity: 0.6
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }

                Repeater {
                    model: root.trustedList

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                        spacing: Kirigami.Units.smallSpacing

                        Kirigami.Icon {
                            source: "phone"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PC3.Label {
                                Layout.fillWidth: true
                                text: modelData.name || modelData.id
                                elide: Text.ElideRight
                            }
                            PC3.Label {
                                Layout.fillWidth: true
                                text: modelData.id
                                elide: Text.ElideMiddle
                                opacity: 0.55
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                font.family: "monospace"
                            }
                        }
                        PC3.ToolButton {
                            enabled: root.canAct
                            icon.name: "edit-delete"
                            PC3.ToolTip.visible: hovered
                            PC3.ToolTip.text: I18n.tr("remove")
                            onClicked: root.removeTrusted(modelData.id)
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // ---- footer ----
        Kirigami.Separator { Layout.fillWidth: true; visible: root.connected }

        PC3.Label {
            Layout.fillWidth: true
            visible: root.connected
            opacity: 0.6
            elide: Text.ElideRight
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: {
                var parts = []
                if (root.state && root.state.last_transfer) {
                    var t = root.state.last_transfer
                    var what = t.direction === "receive" ? I18n.tr("received") : I18n.tr("sent")
                    if (!t.ok)
                        what = I18n.tr("failed")
                    parts.push(I18n.tr("lastTransfer") + ": " + what + (t.count ? " · " + I18n.tr("filesCount", t.count) : ""))
                }
                parts.push(I18n.tr("serviceVersion", root.serviceVersion, root.apiVersion))
                return parts.join("    ")
            }
        }
    }
}
