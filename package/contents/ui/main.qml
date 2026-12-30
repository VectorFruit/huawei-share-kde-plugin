// SPDX-License-Identifier: GPL-3.0-only
// Huawei Share Plasma applet: frontend for the huawei-share-linux daemon.
// Talks D-Bus interface v1 (docs/interface.md in the backend repo) through
// qdbus6; polls GetState as the documented signal-loss fallback.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.notification 1.0
import "js/i18n.js" as I18n
import "js/util.js" as Util

PlasmoidItem {
    id: root

    switchWidth: Kirigami.Units.gridUnit * 22
    switchHeight: Kirigami.Units.gridUnit * 30

    readonly property int expectedApiVersion: 1

    // ---- applet configuration ----
    readonly property bool cfgSendAsFile: Plasmoid.configuration.sendAsFile
    readonly property string cfgClickAction: Plasmoid.configuration.receiveClickAction
    readonly property bool cfgAutoOpen: Plasmoid.configuration.autoOpen
    readonly property int cfgEveryoneMinutes: Plasmoid.configuration.everyoneMinutes
    readonly property bool cfgNotifications: Plasmoid.configuration.notificationsEnabled

    readonly property string coloredIconPath: Qt.resolvedUrl("../icons/huawei-share.svg").toString().replace("file://", "")

    // ---- service state ----
    property var state: null
    property bool connected: false
    property bool versionOk: true
    property string serviceVersion: ""
    property int apiVersion: 0
    property int lastTransferSeq: -1
    property var seenApprovals: ({})
    property var seenSends: ({})
    property var approvalQueue: []
    property var sendQueue: []
    property var trustedList: []
    property string lastFolderError: ""
    property bool clearArmed: false
    property bool serviceStartAttempted: false
    property var interfaceList: []
    property string interfaceConfigured: ""
    property bool interfaceBusy: false

    readonly property var interfaceModel: {
        var items = [{ value: "", label: I18n.tr("interfaceAuto") }]
        for (var i = 0; i < interfaceList.length; i++) {
            var it = interfaceList[i]
            var label = it.name + " · " + it.address
            if (it.wireless)
                label += " · " + I18n.tr("interfaceWireless")
            if (it.active)
                label += " · " + I18n.tr("interfaceActive")
            items.push({ value: it.name, label: label })
        }
        return items
    }
    readonly property int interfaceIndex: {
        for (var i = 0; i < interfaceModel.length; i++) {
            if (interfaceModel[i].value === (interfaceConfigured || ""))
                return i
        }
        return 0
    }

    readonly property bool canAct: connected && versionOk
    readonly property var currentApproval: approvalQueue.length > 0 ? approvalQueue[0] : null
    readonly property var currentSend: sendQueue.length > 0 ? sendQueue[0] : null
    readonly property int pendingCount: state ? state.pending_approvals.length : 0
    readonly property bool dialogsOpen: approvalDialog.visible || sendDialog.visible

    readonly property string statusText: {
        if (!connected)
            return I18n.tr("serviceNotRunning")
        if (!versionOk)
            return I18n.tr("versionMismatch")
        var s = state
        if (!s)
            return I18n.tr("connecting")
        var label
        if (s.presence === "everyone")
            label = s.remaining_seconds > 0 ? I18n.tr("everyoneRemaining", Util.formatRemaining(s.remaining_seconds))
                                          : I18n.tr("modeEveryone", cfgEveryoneMinutes)
        else if (s.presence === "trusted")
            label = I18n.tr("modeTrusted")
        else
            label = I18n.tr("modeHidden")
        if (s.busy)
            label = I18n.tr("transferring") + " · " + label
        return label
    }

    DBusClient { id: client }

    Timer {
        id: pollTimer
        interval: root.expanded || root.dialogsOpen || (root.state && (root.state.busy || root.state.pending_approvals.length > 0 || root.state.pending_sends.length > 0)) ? 1000 : 3000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    // Local countdown between polls, mirroring the GNOME extension.
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (root.state && root.state.presence === "everyone" && root.state.remaining_seconds > 0) {
                var s = root.state
                s.remaining_seconds = Math.max(0, s.remaining_seconds - 1)
                root.state = s
            }
        }
    }

    Timer { id: clearDisarmTimer; interval: 4000; onTriggered: root.clearArmed = false }
    Timer {
        id: serviceStartTimer
        interval: 1500
        onTriggered: root.refresh()
    }
    Timer {
        id: interfaceRefreshTimer
        interval: 1800
        onTriggered: {
            root.refresh()
            root.loadInterfaces()
        }
    }

    Component.onCompleted: refresh()
    onExpandedChanged: {
        if (root.expanded) {
            loadTrusted()
            loadInterfaces()
            refresh()
        } else {
            clearArmed = false
        }
    }

    // ---- state polling ----
    function refresh() {
        client.getState(function(out, ok, err) {
            if (!ok) {
                // After install the user unit is not enabled yet; ask systemd
                // to start it once per session instead of requiring a manual
                // `systemctl --user enable --now`. Retry does the same.
                if (!root.serviceStartAttempted) {
                    root.serviceStartAttempted = true
                    root.startService()
                }
                if (root.connected) {
                    root.connected = false
                    root.state = null
                }
                return
            }
            var s
            try { s = JSON.parse(out) } catch (e) { return }
            var firstConnect = !root.connected
            root.connected = true
            if (firstConnect) {
                root.lastTransferSeq = s.last_transfer ? s.last_transfer.seq : 0
                client.getVersion(function(vout, vok) {
                    if (!vok)
                        return
                    try {
                        var v = JSON.parse(vout)
                        root.apiVersion = v.api_version
                        root.serviceVersion = v.service_version
                        root.versionOk = v.api_version === root.expectedApiVersion
                    } catch (e) {}
                })
                loadTrusted()
                loadInterfaces()
            }
            applyState(s)
        })
    }

    function startService() {
        client.raw("systemctl --user start huawei-share.service", function() {
            serviceStartTimer.restart()
        })
    }

    function retryService() {
        root.serviceStartAttempted = true
        root.startService()
    }

    function applyState(s) {
        root.state = s
        var folderError = s.receive_folder_error || ""
        if (folderError !== root.lastFolderError) {
            root.lastFolderError = folderError
            if (folderError)
                notifySimple(I18n.tr("appTitle"), I18n.tr("folderError", folderError))
        }
        var approvals = s.pending_approvals || []
        var sends = s.pending_sends || []
        var i
        for (i = 0; i < approvals.length; i++) {
            var a = approvals[i]
            if (a && a.id && !root.seenApprovals[a.id]) {
                root.seenApprovals[a.id] = true
                root.approvalQueue.push(a)
            }
        }
        for (i = 0; i < sends.length; i++) {
            var r = sends[i]
            if (r && r.id && !root.seenSends[r.id]) {
                root.seenSends[r.id] = true
                root.sendQueue.push(r)
            }
        }
        // Drop requests the server no longer holds (timeout or handled elsewhere).
        root.approvalQueue = root.approvalQueue.filter(function(a) {
            return approvals.some(function(x) { return x.id === a.id })
        })
        root.sendQueue = root.sendQueue.filter(function(r) {
            return sends.some(function(x) { return x.id === r.id })
        })
        var t = s.last_transfer
        if (t && t.seq && t.seq !== root.lastTransferSeq) {
            if (root.lastTransferSeq >= 0)
                notifyFinished(t)
            root.lastTransferSeq = t.seq
        }
    }

    // ---- presence ----
    function setPresence(mode) {
        if (!canAct)
            return
        var seconds = mode === "everyone" ? Math.max(1, cfgEveryoneMinutes) * 60 : 0
        client.setPresence(mode, seconds, function(out, ok, err) {
            if (!ok || out === "false")
                notifySimple(I18n.tr("appTitle"), I18n.tr("switchFailed", err || "D-Bus"))
            refresh()
        })
    }

    function togglePresence() {
        var visible = root.state && root.state.presence !== "hidden"
        setPresence(visible ? "hidden" : "trusted")
    }

    // ---- sending ----
    function urlToPath(u) {
        return decodeURIComponent(String(u).replace(/^file:\/\//, ""))
    }

    function startSend(paths) {
        if (!canAct || !paths || paths.length === 0)
            return
        client.requestSend(paths, function(out, ok, err) {
            if (!ok) {
                notifySimple(I18n.tr("appTitle"), I18n.tr("requestSendFailed", err || "D-Bus"))
                return
            }
            var r
            try { r = JSON.parse(out) } catch (e) { return }
            if (r.error) {
                notifySimple(I18n.tr("appTitle"), I18n.tr("requestSendFailed", r.error))
                return
            }
            var payload = { id: r.id, files: paths, names: paths.map(Util.baseName) }
            root.seenSends[r.id] = true
            root.sendQueue.push(payload)
        })
    }

    function sendToPeer(peerId) {
        var req = root.currentSend
        if (!req)
            return
        root.sendQueue = root.sendQueue.slice(1)
        client.sendFiles(req.files, peerId, req.id, cfgSendAsFile, function(out, ok, err) {
            if (!ok) {
                notifySimple(I18n.tr("appTitle"), I18n.tr("sendFail", err || "D-Bus"))
                return
            }
            if (out.indexOf("{") === 0) {
                try {
                    var r = JSON.parse(out)
                    if (r.error)
                        notifySimple(I18n.tr("appTitle"), I18n.tr("sendFail", r.error))
                } catch (e) {}
            }
        })
    }

    function cancelSend() {
        root.sendQueue = root.sendQueue.slice(1)
    }

    // ---- approvals ----
    function respondApproval(action) {
        var a = root.currentApproval
        if (!a)
            return
        root.approvalQueue = root.approvalQueue.filter(function(x) { return x.id !== a.id })
        client.respondApproval(a.id, action, function(out, ok, err) {
            if (!ok || out === "false")
                notifySimple(I18n.tr("appTitle"), I18n.tr("approvalFailed", err || "D-Bus"))
            if (action === "trust")
                loadTrusted()
        })
    }

    function dismissApproval() {
        var a = root.currentApproval
        if (a)
            root.approvalQueue = root.approvalQueue.filter(function(x) { return x.id !== a.id })
    }

    // ---- receive folder ----
    function setReceiveFolder(path) {
        if (!canAct || !path)
            return
        client.setReceiveFolder(path, function(out, ok, err) {
            refresh()
        })
    }

    // ---- trusted devices ----
    function loadTrusted() {
        client.listTrusted(function(out, ok) {
            if (!ok)
                return
            try { root.trustedList = JSON.parse(out) } catch (e) {}
        })
    }

    // ---- network interface ----
    function loadInterfaces() {
        client.raw('HELPER=$(command -v huawei-share-interface || echo "$HOME/.local/bin/huawei-share-interface"); "$HELPER" list', function(out, ok) {
            if (!ok || !out)
                return
            try {
                var data = JSON.parse(out)
                root.interfaceList = data.interfaces || []
                root.interfaceConfigured = data.configured || ""
            } catch (e) {}
        })
    }

    function setInterface(value) {
        if (root.interfaceBusy || !root.canAct)
            return
        root.interfaceBusy = true
        var command = 'HELPER=$(command -v huawei-share-interface || echo "$HOME/.local/bin/huawei-share-interface"); "$HELPER" ' + (value ? "set " + value : "auto")
        client.raw(command, function(out, ok) {
            root.interfaceBusy = false
            if (ok && out) {
                try {
                    var data = JSON.parse(out.split("\n")[0])
                    if (data.ok === false)
                        root.notifySimple(I18n.tr("appTitle"), I18n.tr("interfaceFailed", data.error || "error"))
                } catch (e) {}
            } else {
                root.notifySimple(I18n.tr("appTitle"), I18n.tr("interfaceFailed", "helper"))
            }
            interfaceRefreshTimer.restart()
        })
    }

    function removeTrusted(id) {
        client.removeTrusted(id, function(out, ok) {
            if (ok && out === "true")
                loadTrusted()
            else
                notifySimple(I18n.tr("appTitle"), I18n.tr("removeFailed"))
        })
    }

    function clearTrusted() {
        client.clearTrusted(function(out, ok) {
            if (ok) {
                loadTrusted()
                notifySimple(I18n.tr("appTitle"), I18n.tr("trustedCleared", out))
            } else {
                notifySimple(I18n.tr("appTitle"), I18n.tr("clearFailed"))
            }
        })
    }

    // ---- notifications ----
    function notifySimple(title, body) {
        if (!cfgNotifications)
            return
        var n = simpleNotifComp.createObject(root, { title: title, text: body })
        n.sendEvent()
    }

    function notifyFinished(t) {
        if (!cfgNotifications)
            return
        if (t.ok && t.direction === "receive") {
            var files = t.files || []
            var paths = files.map(function(f) { return f.path })
            var names = paths.map(Util.baseName)
            var folder = root.state ? root.state.receive_folder : ""
            var targetFolder
            if (files.length > 0 && files[0].folder)
                targetFolder = files[0].folder
            else if (paths.length > 1)
                targetFolder = Util.commonParent(paths)
            else if (paths.length === 1)
                targetFolder = Util.parentDir(paths[0])
            else
                targetFolder = folder
            var title = names.length > 0 ? Util.namesTitle(names, I18n.tr("andNFiles", names.length)) : I18n.tr("received")
            var body = I18n.tr("receiveOkBody", t.peer || I18n.tr("unknownDevice"), targetFolder || folder)
            var single = files.length === 1
            var comp = single ? receiveSingleNotifComp : receiveMultiNotifComp
            var n = comp.createObject(root, {
                title: title, text: body,
                targetFile: paths[0] || "", targetFolder: targetFolder || folder
            })
            n.sendEvent()
            if (cfgAutoOpen)
                openAfterReceive(single, paths[0] || "", targetFolder || folder)
        } else if (t.ok) {
            notifySimple(I18n.tr("appTitle"), I18n.tr("sendOk", t.count || 0))
        } else {
            var detail = t.detail || t.state || I18n.tr("unknownError")
            var label = t.direction === "receive" ? I18n.tr("receiveFail", detail) : I18n.tr("sendFail", detail)
            notifySimple(I18n.tr("appTitle"), label)
        }
    }

    function openAfterReceive(single, file, folder) {
        client.raw("timeout 5 qdbus6 org.kde.ScreenSaver /ScreenSaver org.kde.ScreenSaver.GetActive", function(out, ok) {
            if (ok && out === "true")
                return
            Qt.openUrlExternally(Util.fileUrl(single && file ? file : folder))
        })
    }

    Component {
        id: simpleNotifComp
        Notification {
            componentName: "huawei-share"
            eventId: "info"
            iconName: root.coloredIconPath
            flags: Notification.CloseOnTimeout
            autoDelete: true
        }
    }

    Component {
        id: receiveSingleNotifComp
        Notification {
            id: singleNotif
            property string targetFile: ""
            property string targetFolder: ""
            componentName: "huawei-share"
            eventId: "received"
            iconName: root.coloredIconPath
            flags: Notification.CloseOnTimeout
            autoDelete: true
            defaultAction: NotificationAction {
                label: root.cfgClickAction === "file" ? I18n.tr("openFile") : I18n.tr("openFolder")
                onActivated: {
                    if (root.cfgClickAction === "file")
                        Qt.openUrlExternally(Util.fileUrl(singleNotif.targetFile))
                    else
                        Qt.openUrlExternally(Util.fileUrl(singleNotif.targetFolder))
                }
            }
            actions: [
                NotificationAction {
                    label: I18n.tr("openFile")
                    onActivated: Qt.openUrlExternally(Util.fileUrl(singleNotif.targetFile))
                },
                NotificationAction {
                    label: I18n.tr("openFolder")
                    onActivated: Qt.openUrlExternally(Util.fileUrl(singleNotif.targetFolder))
                }
            ]
        }
    }

    Component {
        id: receiveMultiNotifComp
        Notification {
            id: multiNotif
            property string targetFile: ""
            property string targetFolder: ""
            componentName: "huawei-share"
            eventId: "received"
            iconName: root.coloredIconPath
            flags: Notification.CloseOnTimeout
            autoDelete: true
            defaultAction: NotificationAction {
                label: I18n.tr("openFolder")
                onActivated: Qt.openUrlExternally(Util.fileUrl(multiNotif.targetFolder))
            }
        }
    }

    // ---- dialogs ----
    ApprovalDialog {
        id: approvalDialog
        payload: root.currentApproval
        visible: payload !== null
        enabled: root.canAct
        onActionSelected: function(action) { root.respondApproval(action) }
        onDismissed: root.dismissApproval()
    }

    SendTargetDialog {
        id: sendDialog
        request: root.currentSend
        peers: root.state ? root.state.peers : []
        visible: request !== null
        enabled: root.canAct
        onSendSelected: function(peerId) { root.sendToPeer(peerId) }
        onCancelled: root.cancelSend()
    }

    FileDialog {
        id: fileDialog
        title: I18n.tr("pickFilesTitle")
        fileMode: FileDialog.OpenFiles
        onAccepted: {
            var paths = []
            for (var i = 0; i < selectedFiles.length; i++)
                paths.push(root.urlToPath(selectedFiles[i]))
            if (paths.length > 0)
                root.startSend(paths)
            else
                root.notifySimple(I18n.tr("appTitle"), I18n.tr("noFilesSelected"))
        }
    }

    FolderDialog {
        id: sendFolderDialog
        title: I18n.tr("pickFolderTitle")
        onAccepted: root.startSend([root.urlToPath(currentFolder)])
    }

    FolderDialog {
        id: receiveFolderDialog
        title: I18n.tr("pickFolderReceive")
        onAccepted: root.setReceiveFolder(root.urlToPath(currentFolder))
    }

    // ---- representations ----
    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    toolTipMainText: I18n.tr("appTitle")
    toolTipSubText: root.statusText
}
