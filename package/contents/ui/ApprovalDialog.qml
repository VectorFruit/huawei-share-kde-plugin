// SPDX-License-Identifier: GPL-3.0-only
// Receive approval popup: trust / once / reject, mirroring the GNOME menu.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.components 3.0 as PC3
import org.kde.kirigami as Kirigami
import "js/i18n.js" as I18n
import "js/util.js" as Util

Window {
    id: dlg

    property var payload: null
    property bool enabled: true

    signal actionSelected(string action)
    signal dismissed()

    title: I18n.tr("approvalTitle")
    flags: Qt.Dialog
    color: Kirigami.Theme.backgroundColor
    width: Kirigami.Units.gridUnit * 26
    height: Kirigami.Units.gridUnit * 12
    x: dlg.screen ? (dlg.screen.desktopAvailableWidth - width) / 2 : 0
    y: dlg.screen ? (dlg.screen.desktopAvailableHeight - height) / 3 : 0

    onClosing: function(close) { dlg.dismissed() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                source: Qt.resolvedUrl("../icons/huawei-share.svg")
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
            }
            Kirigami.Heading {
                level: 3
                text: I18n.tr("approvalTitle")
            }
        }

        PC3.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: dlg.payload ? I18n.tr("approvalWantSend",
                dlg.payload.peer || I18n.tr("unknownDevice"),
                dlg.payload.count, Util.formatBytes(dlg.payload.total)) : ""
        }

        PC3.Label {
            Layout.fillWidth: true
            visible: dlg.payload && dlg.payload.short_fingerprint
            text: dlg.payload ? I18n.tr("fingerprint", dlg.payload.short_fingerprint) : ""
            font.family: "monospace"
            elide: Text.ElideMiddle
            opacity: 0.7

            MouseArea {
                id: fpHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }
            PC3.ToolTip.visible: fpHover.containsMouse && dlg.payload
            PC3.ToolTip.text: dlg.payload ? dlg.payload.fingerprint : ""
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PC3.Button {
                Layout.fillWidth: true
                text: I18n.tr("trustAndReceive")
                icon.name: "security-high"
                enabled: dlg.enabled
                onClicked: dlg.actionSelected("trust")
            }
            PC3.Button {
                Layout.fillWidth: true
                text: I18n.tr("receiveOnce")
                icon.name: "document-import"
                enabled: dlg.enabled
                onClicked: dlg.actionSelected("once")
            }
            PC3.Button {
                Layout.fillWidth: true
                text: I18n.tr("reject")
                icon.name: "dialog-cancel"
                enabled: dlg.enabled
                onClicked: dlg.actionSelected("reject")
            }
        }
    }
}
