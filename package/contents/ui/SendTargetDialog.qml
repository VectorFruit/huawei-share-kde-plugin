// SPDX-License-Identifier: GPL-3.0-only
// Device picker for a pending send request; peers refresh with each poll.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.components 3.0 as PC3
import org.kde.kirigami as Kirigami
import "js/i18n.js" as I18n
import "js/util.js" as Util

Window {
    id: dlg

    property var request: null
    property var peers: []
    property bool enabled: true

    signal sendSelected(string peerId)
    signal cancelled()

    title: I18n.tr("selectDevice")
    flags: Qt.Dialog
    color: Kirigami.Theme.backgroundColor
    width: Kirigami.Units.gridUnit * 22
    height: Kirigami.Units.gridUnit * 22
    x: dlg.screen ? (dlg.screen.desktopAvailableWidth - width) / 2 : 0
    y: dlg.screen ? (dlg.screen.desktopAvailableHeight - height) / 3 : 0

    onClosing: function(close) { dlg.cancelled() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Heading {
            level: 3
            text: I18n.tr("selectDevice")
        }

        PC3.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            opacity: 0.8
            text: dlg.request
                ? Util.namesTitle(dlg.request.names, I18n.tr("andNFiles", dlg.request.names.length))
                  + " · " + I18n.tr("filesCount", dlg.request.files.length)
                : ""
        }

        PC3.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: dlg.peers.length > 0

            ListView {
                id: peerList
                model: dlg.peers
                spacing: Kirigami.Units.smallSpacing

                delegate: PC3.ItemDelegate {
                    width: ListView.view.width
                    enabled: dlg.enabled
                    onClicked: dlg.sendSelected(modelData.id)

                    contentItem: RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            source: modelData.kind === "tablet" ? "computer-tablet" : "phone"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                        }
                        ColumnLayout {
                            spacing: 0
                            PC3.Label {
                                text: modelData.name || "Huawei"
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            PC3.Label {
                                visible: (modelData.brand || "") !== "" || (modelData.kind || "") !== ""
                                text: [modelData.brand, modelData.kind].filter(function(x) { return x }).join(" · ")
                                opacity: 0.6
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: dlg.peers.length === 0
            spacing: Kirigami.Units.largeSpacing

            Item { Layout.fillHeight: true }
            PC3.BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: dlg.visible
            }
            PC3.Label {
                Layout.alignment: Qt.AlignHCenter
                text: I18n.tr("noDevices")
            }
            PC3.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                opacity: 0.6
                text: I18n.tr("noDevicesHint")
            }
            Item { Layout.fillHeight: true }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            PC3.Button {
                text: I18n.tr("cancel")
                icon.name: "dialog-cancel"
                onClicked: dlg.cancelled()
            }
        }
    }
}
