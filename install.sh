#!/usr/bin/env bash
# wired-rice installer — Serial Experiments Lain / "Wired" theme for Fedora KDE Plasma 6.
#
#   ./install.sh             full install (asks for sudo for packages, login screen and lock screen)
#   ./install.sh --dry-run   only prints what it would do
#   ./install.sh --no-sudo   skips everything that needs sudo (packages, login screen, lock blur)
#   ./install.sh --files-only  only copies the files (no packages, no commands)
#
# Run it as your normal user, inside a KDE Plasma session, after the first login on the new system.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
REPO="$(pwd)"
DRY=0; SUDO=1; CMDS=1
for a in "$@"; do case "$a" in --dry-run) DRY=1;; --no-sudo) SUDO=0;; --files-only) CMDS=0; SUDO=0;; *) echo "unknown option: $a"; exit 1;; esac; done

P='\e[38;2;245;169;200m'; D='\e[38;2;110;100;112m'; Z='\e[0m'
step() { printf "\n${P}+-- %s --+${Z}\n" "$*"; }
run()  { if [ $DRY = 1 ] || [ $CMDS = 0 ]; then printf "${D}  would run:${Z} %s\n" "$*"; else "$@"; fi; }
note() { printf "${D}  %s${Z}\n" "$*"; }

[ "$EUID" -ne 0 ] || { echo "Run it as your normal user, not with sudo (it asks for sudo when needed)."; exit 1; }
command -v plasmashell >/dev/null || { echo "This needs KDE Plasma 6."; exit 1; }

OLD_HOME=/home/sh1zzen
OLD_PICS="$OLD_HOME/Imágenes"
PICS="$(xdg-user-dir PICTURES 2>/dev/null || true)"; { [ -z "$PICS" ] || [ "$PICS" = "$HOME" ]; } && PICS="$HOME/Pictures"
WALL_NAME="61352_serial_experiments_lain.jpg"

# ── 1. packages ────────────────────────────────────────────────────────────────
PKGS=(papirus-icon-theme jetbrains-mono-fonts-all ghostty rofi cava btop fastfetch playerctl
      python3-pillow ImageMagick libdnf5-plugin-actions qt6-qttools kwin-effect-roundcorners)
if [ $SUDO = 1 ]; then
  step "packages"
  if ! rpm -q ghostty >/dev/null 2>&1; then run sudo dnf -y copr enable scottames/ghostty; fi
  if ! rpm -q kwin-effect-roundcorners >/dev/null 2>&1; then run sudo dnf -y copr enable matinlotfali/KDE-Rounded-Corners; fi   # pink window outline
  missing=(); for p in "${PKGS[@]}"; do rpm -q "$p" >/dev/null 2>&1 || missing+=("$p"); done
  if [ ${#missing[@]} -gt 0 ]; then run sudo dnf -y install "${missing[@]}"; else note "all packages already installed"; fi
fi

# ── 2. files ───────────────────────────────────────────────────────────────────
step "files"
PREV="$HOME/.wired-rice-previous/$(date +%Y%m%d-%H%M%S)"
copy_one() {   # copy ./home/<rel> to ~/<rel> (wallpapers go to the localized Pictures folder)
  local rel="$1" src="$REPO/home/$1" dst
  case "$rel" in Imágenes/*) dst="$PICS/${rel#Imágenes/}";; *) dst="$HOME/$rel";; esac
  [ -e "$src" ] || { note "not in repo (skipped): $rel"; return; }
  if [ -e "$dst" ] && [ $DRY = 0 ]; then mkdir -p "$PREV/$(dirname "$rel")"; cp -a "$dst" "$PREV/$rel"; fi
  if [ $DRY = 1 ]; then printf "${D}  would copy:${Z} %s\n" "$rel"; return; fi
  mkdir -p "$(dirname "$dst")"; rm -rf "$dst"; cp -a "$src" "$dst"
}
# plasma must not be running while its layout file is replaced
run systemctl --user stop plasma-plasmashell.service
while IFS= read -r line; do
  line="${line%%#*}"; line="$(echo "$line" | sed 's/[[:space:]]*$//')"; [ -z "$line" ] && continue
  copy_one "${line#\?}"
done < manifest.txt
[ $DRY = 1 ] || { [ -d "$PREV" ] && note "files that were already there are saved in $PREV"; }

# adapt hardcoded paths if the user / home / pictures folder changed
if [ $DRY = 0 ]; then
  for f in "$HOME/.config/kscreenlockerrc" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$HOME/.local/bin/wired-login-theme"; do
    [ -f "$f" ] && sed -i -e "s#$OLD_PICS#$PICS#g" -e "s#$OLD_HOME#$HOME#g" "$f"
  done
  chmod +x "$HOME"/.local/bin/wired-*
  # the desktop layout belongs to an "activity" whose id is different on every install
  OLD_ACT=$(grep -m1 -o 'activityId=[0-9a-f-]\{36\}' "$REPO/home/.config/plasma-org.kde.plasma.desktop-appletsrc" | cut -d= -f2 || true)
  NEW_ACT=$(awk -F= '/^\[activities\]/{a=1;next} /^\[/{a=0} a&&$1~/^[0-9a-f-]{36}$/{print $1; exit}' "$HOME/.config/kactivitymanagerdrc" 2>/dev/null || true)
  if [ -n "$OLD_ACT" ] && [ -n "$NEW_ACT" ] && [ "$OLD_ACT" != "$NEW_ACT" ]; then
    sed -i "s#$OLD_ACT#$NEW_ACT#g" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"; note "desktop moved to activity $NEW_ACT"
  fi
fi

# ── 3. themes ──────────────────────────────────────────────────────────────────
step "colors, fonts, icons"
run plasma-apply-colorscheme WiredPastel
run "$HOME/.local/bin/wired-finish"                      # Papirus-Wired (pink folders) + JetBrains Mono
run python3 -I "$HOME/.local/share/wired/pinkify-icons.py"   # Papirus-Wired-Pink (everything pink)
run /usr/libexec/plasma-changeicons Papirus-Wired-Pink
run "$HOME/.local/bin/wired-pink-apps"                   # apps that Papirus doesn't know
if [ -d "$HOME/.local/lib/claude-desktop/resources" ]; then run "$HOME/.local/bin/wired-claude-tray"; fi   # pink tray icon
if flatpak info com.rtosta.zapzap >/dev/null 2>&1 && [ -f "$HOME/.var/app/com.rtosta.zapzap/wired/sitecustomize.py" ]; then   # pink zapzap tray icon
  run flatpak override --user --env=PYTHONPATH="$HOME/.var/app/com.rtosta.zapzap/wired" com.rtosta.zapzap
fi

# pixel/line icons on the desktop folders (only for folders that exist)
DESK="$(xdg-user-dir DESKTOP 2>/dev/null || true)"; { [ -z "$DESK" ] || [ "$DESK" = "$HOME" ]; } && DESK="$HOME/Desktop"
for pair in "Programas:apps" "Carpetas:folders" "Juegos:games" "Coding:coding"; do
  d="$DESK/${pair%%:*}"; g="${pair##*:}"
  [ -d "$d" ] || continue
  if [ $DRY = 1 ] || [ $CMDS = 0 ]; then note "would set icon of $d"; else printf '[Desktop Entry]\nIcon=%s/.local/share/icons/wired-desk/folder-%s.svg\n' "$HOME" "$g" > "$d/.directory"; fi
done
for t in "$DESK"/trash*.desktop; do
  [ -f "$t" ] || continue
  run kwriteconfig6 --file "$t" --group "Desktop Entry" --key Icon "$HOME/.local/share/icons/wired-desk/trash-full.svg"
  run kwriteconfig6 --file "$t" --group "Desktop Entry" --key EmptyIcon "$HOME/.local/share/icons/wired-desk/trash.svg"
done

# ── 4. kwin (tiling, glitch effect, borders) and plasma ────────────────────────
step "kwin + plasma"
run qdbus-qt6 org.kde.KWin /KWin reconfigure
run qdbus-qt6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect scale
run qdbus-qt6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect wired_glitch
run qdbus-qt6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kwin4_effect_shapecorners
run kbuildsycoca6
run systemctl --user reset-failed plasma-plasmashell.service
run systemctl --user start plasma-plasmashell.service
[ $DRY = 1 ] || [ $CMDS = 0 ] || sleep 6   # let plasmashell come up before talking to it

# ── 5. login screen + lock screen (system files, needs sudo) ───────────────────
if [ $SUDO = 1 ]; then
  step "login screen + lock screen (sudo)"
  [ -f "$PICS/wallpapers/$WALL_NAME" ] && run sudo "$HOME/.local/bin/wired-login" "$PICS/wallpapers/$WALL_NAME"
  run sudo "$HOME/.local/bin/wired-login-theme"
  run sudo "$HOME/.local/bin/wired-lock-noblur"
fi

# wallpaper of the desktop + lock screen
if [ -f "$PICS/wallpapers/$WALL_NAME" ]; then run "$HOME/.local/bin/wired-wall" "$PICS/wallpapers/$WALL_NAME"; fi

step "done"
echo "  log out and back in once so every app picks up the theme."
echo "  shortcuts: ctrl+alt+c terminal · ctrl+alt+b launcher · meta+l lock · desk 2 = wired workspace (wired-workspace)"
