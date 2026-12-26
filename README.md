# wired-rice

Serial Experiments Lain / "Wired" rice for **Fedora KDE Plasma 6** — pastel pink `#f5a9c8`, ascii / pixel style.

```
+-- PROTOCOL 7 :: present day, present time --+
```

## Screenshots

**Desktop**: the wallpaper carries the wired overlay (PROTOCOL 7, time, messages, uptime) under thin line-art icons. The top bar has music, stats, status icons and a pixel clock; the text dock sits at the bottom.
![desktop](screenshots/desktop.png)

**Tiling**: Krohnkite inside KWin, a pink outline on the active window, Ghostty with the NAVI fastfetch logo, and the pink icon theme in Dolphin.
![tiling](screenshots/tiling.png)

**desk 2**: `wired-workspace` opens btop, a pixel clock, now playing, system info and cava.
![workspace](screenshots/workspace.png)

**Top bar menus**: now playing with the album art in ascii, detailed stats, and sound / wifi / bluetooth / power.
![top bar menus](screenshots/top-bar-menus.png)

**Launcher**: rofi, `ctrl+alt+b`.
![launcher](screenshots/launcher.png)

**Lock screen** (no blur) and **login screen**:
![lock screen](screenshots/lock-screen.png)
![login screen](screenshots/login-screen.png)

## Reinstall after formatting

1. Install Fedora KDE, log in once.
2. Copy this folder anywhere (or `git clone` it) and run:

   ```bash
   cd wired-rice
   ./install.sh --dry-run   # see what it will do
   ./install.sh             # do it (asks for sudo)
   ```

3. Log out and back in.

`--no-sudo` skips packages, login screen and lock-screen blur.
Files that were already on the system are copied to `~/.wired-rice-previous/<date>/` before being replaced.

## Saving changes

After tweaking anything, run `./save.sh` (copies the current system into `home/`) and commit.
To add a new file to the rice, add its path to `manifest.txt` first.

## What's in here

| part | where |
|---|---|
| colors (WiredPastel), fonts (JetBrains Mono), icon theme setting | `.config/kdeglobals`, `.local/share/color-schemes` |
| top bar + dock widgets: music (scrolling title), stats, status, clock, dock, desk switcher | `.local/share/plasma/plasmoids/org.wired.*` |
| desktop wallpaper with the wired overlay (scanlines, PROTOCOL 7, time, messages, uptime) — drawn under the icons, so the whole desktop stays clickable | `.local/share/plasma/wallpapers/org.wired.desk` |
| panel layout + desktop widgets positions | `.config/plasma-org.kde.plasma.desktop-appletsrc` |
| lock screen (block clock, texts) | `.local/share/plasma/wallpapers/org.wired.lock`, `.config/kscreenlockerrc` |
| login screen (same style, line icons) | `.local/share/wired/login-theme`, installed by `wired-login-theme` (sudo) |
| no blur on the lock screen (+ dnf hook that re-applies it after updates) | `wired-lock-noblur` (sudo) |
| tiling: Krohnkite (patched to keep title bars on maximized windows), title bar rules, pink glow | `.local/share/kwin/scripts/krohnkite`, `.config/kwinrc`, `kwinrulesrc`, `breezerc` |
| pink outline on the active window (KDE Rounded Corners, copr `matinlotfali/KDE-Rounded-Corners`, settings in `kwinrc [Round-Corners]`) | `kwin-effect-roundcorners` |
| glitch effect when windows open/close | `.local/share/kwin/effects/wired_glitch` |
| shortcuts (ctrl+alt+c ghostty, ctrl+alt+b rofi) | `.config/kglobalshortcutsrc` |
| desktop folder icons (thin pink line art) | `.local/share/icons/wired-desk` |
| pink icon theme (generated, ~200 MB, not stored) | `pinkify-icons.py` → `Papirus-Wired-Pink` |
| ghostty (crt shader), rofi launcher, fastfetch (navi), btop, cava, bash prompt | `.config/*`, `.bashrc.d/wired-prompt.sh` |
| desk 2 "wired workspace" (btop, clock, music, info, cava) | `wired-workspace` |
| wallpaper | `Imágenes/wallpapers` |

## Commands

| command | does |
|---|---|
| `wired-workspace` / `wired-workspace close` | opens / closes the panels on desk 2 |
| `wired-wall <image>` | wallpaper for desktop + lock screen (`wired-wall` alone = slideshow, without the overlay) |
| `sudo wired-login <image>` | login screen wallpaper |
| `sudo wired-login-theme [--undo]` | wired login screen / back to Fedora's |
| `sudo wired-lock-noblur [--undo]` | lock screen without blur / with KDE's blur |
| `wired-pink-apps` | pink icon for apps installed later that don't have one |
| `python3 ~/.local/share/wired/pinkify-icons.py` | rebuild the pink icon theme (after a Papirus update) |
| `wired-claude-tray` | pink Claude tray icon (after Claude updates; restart Claude) |
| `flatpak override --user --unset-env=PYTHONPATH com.rtosta.zapzap` | back to the green ZapZap tray icon (the pink one is a small python patch in `~/.var/app/com.rtosta.zapzap/wired`) |
| `wired-log`, `wired-todo` | journal viewer / ascii todo list (not in the workspace, run them in any terminal) |

## Notes

- Made for 1920x1080; desktop widget positions are stored for that resolution.
- Ghostty comes from the `scottames/ghostty` copr, the window outline from `matinlotfali/KDE-Rounded-Corners`.
- Claude tray icon, Postman / MySQL Workbench / Zenmap / Burp launchers are handled by `wired-pink-apps` if those apps are installed.
