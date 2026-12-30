// SPDX-License-Identifier: GPL-3.0-only
// D-Bus client for io.github.octopustank.HuaweiShare, built on qdbus6 calls
// through the plasma5support executable engine. Calls are serialized; each
// callback receives (stdout, ok, stderr).
import QtQuick
import org.kde.plasma.plasma5support 2.0

QtObject {
    id: client

    readonly property string busName: "io.github.octopustank.HuaweiShare"
    readonly property string objectPath: "/io/github/octopustank/HuaweiShare"
    readonly property string iface: "io.github.octopustank.HuaweiShare"
    property int timeoutSec: 15

    property var _queue: []
    property bool _running: false
    property var _current: null

    property DataSource _ds: DataSource {
        dataEngine: "executable"
        onNewData: (sourceName, data) => {
            // The engine may deliver stdout before the exit code; wait for it.
            if (!("exit code" in data)) {
                if (client._current)
                    client._current.buf = (client._current.buf || "") + (data["stdout"] || "")
                return
            }
            client._ds.disconnectSource(sourceName)
            var item = client._current
            client._current = null
            client._running = false
            if (item && item.callback) {
                var out = (item.buf || "") + (data["stdout"] || "")
                item.callback(String(out).trim(), data["exit code"] === 0, String(data["stderr"] || "").trim())
            }
            client._next()
        }
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function call(method, arg, callback) {
        _queue.push({ method: method, arg: arg, callback: callback, buf: "" })
        _next()
    }

    function callJson(method, payload, callback) {
        call(method, JSON.stringify(payload), callback)
    }

    // Arbitrary command escape hatch (e.g. screen-lock check on another bus).
    function raw(command, callback) {
        _queue.push({ raw: command, callback: callback, buf: "" })
        _next()
    }

    function _next() {
        if (_running || _queue.length === 0)
            return
        _running = true
        var item = _queue.shift()
        _current = item
        var cmd
        if (item.raw !== undefined) {
            cmd = item.raw
        } else {
            cmd = "timeout " + timeoutSec + " qdbus6 " + busName + " " + objectPath + " " + iface + "." + item.method
            if (item.arg !== undefined && item.arg !== null)
                cmd += " " + shellQuote(item.arg)
        }
        _ds.connectSource(cmd)
    }

    function getVersion(cb) { call("GetVersion", undefined, cb) }
    function getState(cb) { call("GetState", undefined, cb) }
    function setPresence(mode, seconds, cb) { callJson("SetPresence", { mode: mode, seconds: seconds }, cb) }
    function listTrusted(cb) { call("ListTrusted", undefined, cb) }
    function removeTrusted(id, cb) { call("RemoveTrusted", id, cb) }
    function clearTrusted(cb) { call("ClearTrusted", undefined, cb) }
    function setReceiveFolder(path, cb) { call("SetReceiveFolder", path, cb) }
    function requestSend(paths, cb) { callJson("RequestSend", paths, cb) }
    function sendFiles(paths, peerId, requestId, sendAsFile, cb) {
        callJson("SendFiles", { uris: paths, peer_id: peerId, request_id: requestId, send_as_file: sendAsFile }, cb)
    }
    function respondApproval(id, action, cb) { callJson("RespondApproval", { id: id, action: action }, cb) }
}
