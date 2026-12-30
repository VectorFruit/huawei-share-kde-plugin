#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Remove the manual user-level install so the AUR packages take over.
# Run this only AFTER installing huawei-share-linux and huawei-share-kde-plugin:
#   paru -S huawei-share-linux huawei-share-kde-plugin
set -euo pipefail

if ! pacman -Qq huawei-share-linux huawei-share-kde-plugin >/dev/null 2>&1; then
    echo "Install the AUR packages first: paru -S huawei-share-linux huawei-share-kde-plugin" >&2
    exit 1
fi

rm -rf "$HOME/.local/share/plasma/plasmoids/io.github.vectorfruit.huaweishare"
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/huawei-share.svg"
rm -f "$HOME/.local/share/kio/servicemenus/huawei-share.desktop"
rm -f "$HOME/.local/share/knotifications6/huawei-share.notifyrc"
rm -f "$HOME/.local/bin/huawei-share" \
      "$HOME/.local/bin/huawei-share-daemon" \
      "$HOME/.local/bin/huawei-share-send" \
      "$HOME/.local/bin/huawei-share-clipboard-send" \
      "$HOME/.local/bin/huawei-share-interface"
rm -f "$HOME/.config/systemd/user/huawei-share.service"
rm -f "$HOME/.local/share/dbus-1/services/io.github.octopustank.HuaweiShare.service"
rm -f "$HOME/.local/share/nautilus/scripts/Huawei Share"

systemctl --user daemon-reload
systemctl --user enable --now huawei-share.service
systemctl --user try-restart plasma-plasmashell.service || true

echo "Done. The system packages now own the applet, helpers and daemon service."
echo "Open the system tray (Status and Notifications) and click Huawei Share."
