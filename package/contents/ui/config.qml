// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "js/i18n.js" as I18n

Kirigami.FormLayout {
    property alias cfg_sendAsFile: sendAsFileCheck.checked
    property alias cfg_autoOpen: autoOpenCheck.checked
    property alias cfg_notificationsEnabled: notificationsCheck.checked
    property int cfg_everyoneMinutes: 10
    property string cfg_receiveClickAction: "folder"

    QQC2.CheckBox {
        id: sendAsFileCheck
        Kirigami.FormData.label: I18n.tr("cfgSendAsFile")
        text: I18n.tr("sendAsFileHint")
    }

    QQC2.ComboBox {
        id: clickActionCombo
        Kirigami.FormData.label: I18n.tr("cfgClickAction")
        model: [I18n.tr("cfgClickFolder"), I18n.tr("cfgClickFile")]
        currentIndex: cfg_receiveClickAction === "file" ? 1 : 0
        onActivated: function(index) { cfg_receiveClickAction = index === 1 ? "file" : "folder" }
    }

    QQC2.CheckBox {
        id: autoOpenCheck
        Kirigami.FormData.label: I18n.tr("cfgAutoOpen")
        text: I18n.tr("cfgAutoOpenHint")
    }

    QQC2.SpinBox {
        Kirigami.FormData.label: I18n.tr("cfgEveryoneMinutes")
        from: 1
        to: 120
        value: cfg_everyoneMinutes
        onValueModified: cfg_everyoneMinutes = value
    }

    QQC2.CheckBox {
        id: notificationsCheck
        Kirigami.FormData.label: I18n.tr("cfgNotifications")
        text: I18n.tr("cfgNotifications")
    }
}
