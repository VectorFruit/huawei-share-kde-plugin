// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: compact
    implicitWidth: Kirigami.Units.gridUnit * 1.6
    implicitHeight: Kirigami.Units.gridUnit * 1.6

    Kirigami.Icon {
        id: panelIcon
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        source: Qt.resolvedUrl("../icons/huawei-share-symbolic.svg")
        isMask: true
        color: Kirigami.Theme.textColor
        opacity: root.connected ? 1.0 : 0.45

        SequentialAnimation on opacity {
            running: root.state && root.state.busy
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 0.35; duration: 600 }
            NumberAnimation { from: 0.35; to: 1.0; duration: 600 }
        }
    }

    Rectangle {
        id: badge
        visible: root.pendingCount > 0
        anchors.top: parent.top
        anchors.right: parent.right
        width: Math.max(Kirigami.Units.gridUnit * 0.9, compact.width * 0.35)
        height: width
        radius: width / 2
        color: Kirigami.Theme.negativeTextColor

        Text {
            anchors.centerIn: parent
            text: root.pendingCount
            color: "white"
            font.pixelSize: parent.height * 0.65
            font.bold: true
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }
}
