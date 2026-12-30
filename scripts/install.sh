#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Install the Huawei Share Plasma applet and desktop integration (user-only,
# no root). Mirrors the upstream install-nautilus.sh style: --dry-run first.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_ID="io.github.vectorfruit.huaweishare"
DRY_RUN=0
UNINSTALL=0

usage() {
    cat <<EOF
Usage: ./scripts/install.sh [--dry-run] [--uninstall]

  --dry-run     print what would be done, change nothing
  --uninstall   remove the applet and all installed integration files
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage; exit 1 ;;
    esac
done

run() {
    if [ "$DRY_RUN" = 1 ]; then
        echo "[dry-run] $*"
    else
        "$@"
    fi
}

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_HOME="$HOME/.local/bin"
ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
MENU_DIR="$DATA_HOME/kio/servicemenus"
NOTIFY_DIR="$DATA_HOME/knotifications6"

if [ "$UNINSTALL" = 1 ]; then
    if command -v kpackagetool6 >/dev/null 2>&1; then
        run kpackagetool6 -t Plasma/Applet -r "$PLUGIN_ID" || true
    fi
    run rm -f "$ICON_DIR/huawei-share.svg"
    run rm -f "$MENU_DIR/huawei-share.desktop"
    run rm -f "$NOTIFY_DIR/huawei-share.notifyrc"
    run rm -f "$BIN_HOME/huawei-share-send" "$BIN_HOME/huawei-share-clipboard-send"
    run rm -f "$BIN_HOME/huawei-share-interface"
    if [ "$DRY_RUN" = 0 ] && command -v kbuildsycoca6 >/dev/null 2>&1; then
        kbuildsycoca6 >/dev/null 2>&1 || true
    fi
    echo "Uninstalled. Remove the widget from your panel manually if present."
    exit 0
fi

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "kpackagetool6 not found. Install Plasma 6 (plasma-sdk/plasma-workspace) first." >&2
    exit 1
fi

echo "Installing Huawei Share Plasma applet ($PLUGIN_ID)"

if kpackagetool6 -t Plasma/Applet -s "$PLUGIN_ID" >/dev/null 2>&1; then
    run kpackagetool6 -t Plasma/Applet -u "$HERE/package"
else
    run kpackagetool6 -t Plasma/Applet -i "$HERE/package"
fi

run mkdir -p "$ICON_DIR" "$MENU_DIR" "$NOTIFY_DIR" "$BIN_HOME"
run install -m 0644 "$HERE/package/contents/icons/huawei-share.svg" "$ICON_DIR/huawei-share.svg"
run install -m 0644 "$HERE/servicemenu/huawei-share.desktop" "$MENU_DIR/huawei-share.desktop"
run install -m 0644 "$HERE/misc/huawei-share.notifyrc" "$NOTIFY_DIR/huawei-share.notifyrc"
run install -m 0755 "$HERE/scripts/huawei-share-send" "$BIN_HOME/huawei-share-send"
run install -m 0755 "$HERE/scripts/huawei-share-clipboard-send" "$BIN_HOME/huawei-share-clipboard-send"
run install -m 0755 "$HERE/scripts/huawei-share-interface" "$BIN_HOME/huawei-share-interface"

if [ "$DRY_RUN" = 0 ]; then
    if command -v update-icon-caches >/dev/null 2>&1; then
        update-icon-caches "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
    fi
    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        kbuildsycoca6 >/dev/null 2>&1 || true
    fi
fi

cat <<EOF

Done. Next steps:
  1. Start the backend daemon (from huawei-share-linux):
       huawei-share daemon --name "你的电脑名"
  2. The widget joins the system tray automatically (restart plasmashell or
     re-login if it does not appear). Optionally add it as a standalone
     panel widget: right-click panel > Add Widgets > "Huawei Share".
  3. Dolphin: Settings > Configure Dolphin > Context Menu > enable "Huawei Share".
  4. Optional clipboard shortcut: System Settings > Shortcuts > Custom Shortcuts
     > New > Global Shortcut > Command/URL: huawei-share-clipboard-send
     (make sure ~/.local/bin is in PATH).
EOF
