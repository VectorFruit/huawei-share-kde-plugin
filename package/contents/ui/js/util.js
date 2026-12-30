// SPDX-License-Identifier: GPL-3.0-only

function formatBytes(n) {
    n = Number(n) || 0
    if (n < 1024) return n + " B"
    var units = ["KiB", "MiB", "GiB", "TiB"]
    var v = n
    for (var i = 0; i < units.length; i++) {
        v = v / 1024
        if (v < 1024 || i === units.length - 1)
            return (v >= 100 ? Math.round(v) : v.toFixed(1)) + " " + units[i]
    }
    return n + " B"
}

function formatRemaining(seconds) {
    seconds = Math.max(0, Math.floor(seconds))
    var m = Math.floor(seconds / 60)
    var s = seconds % 60
    return m + ":" + (s < 10 ? "0" : "") + s
}

function baseName(path) {
    var p = String(path)
    var i = p.lastIndexOf("/")
    return i >= 0 ? p.substring(i + 1) : p
}

function parentDir(path) {
    var p = String(path)
    var i = p.lastIndexOf("/")
    if (i <= 0) return "/"
    return p.substring(0, i)
}

// Longest common directory prefix of absolute paths.
function commonParent(paths) {
    if (!paths || paths.length === 0) return ""
    var parts = String(paths[0]).split("/")
    for (var i = 1; i < paths.length; i++) {
        var other = String(paths[i]).split("/")
        var j = 0
        while (j < parts.length && j < other.length && parts[j] === other[j]) j++
        parts = parts.slice(0, j)
    }
    // paths are files: drop the last segment unless it is a shared directory
    var joined = parts.join("/")
    return joined || "/"
}

// Elide long file names keeping the extension.
function elideName(name, max) {
    name = String(name)
    if (name.length <= max) return name
    var dot = name.lastIndexOf(".")
    var ext = dot > 0 && name.length - dot <= 8 ? name.substring(dot) : ""
    var keep = max - ext.length - 1
    if (keep < 4) keep = 4
    return name.substring(0, keep) + "…" + ext
}

// Notification title: 1 name, 2 names, or first two + "and N files".
function namesTitle(names, andNFiles) {
    if (!names || names.length === 0) return ""
    var sep = Qt.locale().name.toLowerCase().indexOf("zh") === 0 ? "、" : ", "
    var a = elideName(names[0], 40)
    if (names.length === 1) return a
    var b = elideName(names[1], 40)
    if (names.length === 2) return a + sep + b
    return a + sep + b + " " + andNFiles
}

function fileUrl(path) {
    return "file://" + encodeURI(String(path))
}
