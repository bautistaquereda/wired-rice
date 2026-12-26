#!/bin/bash
# deskshot.sh <out.png>: screenshot of the bare desktop (no windows) via a temporary empty virtual desktop
V="qdbus-qt6 org.kde.KWin /VirtualDesktopManager"
q() { qdbus-qt6 org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.$1 org.kde.KWin.VirtualDesktopManager current $2; }
cur=$(q Get)
$V org.kde.KWin.VirtualDesktopManager.createDesktop 2 tmpshot; sleep 0.8
id=$(qdbus-qt6 --literal org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Get org.kde.KWin.VirtualDesktopManager desktops | grep -o '[0-9a-f-]\{36\}", "tmpshot' | cut -c1-36)
q Set "$id"; sleep 1.5
timeout 10 spectacle -b -n -f -o "$1"
q Set "$cur"; sleep 0.5; $V org.kde.KWin.VirtualDesktopManager.removeDesktop "$id"
