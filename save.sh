#!/usr/bin/env bash
# save.sh: copies the current rice from this system into ./home (run it after you tweak something, then commit)
set -e
cd "$(dirname "$(readlink -f "$0")")"
missing=0
while IFS= read -r line; do
  line="${line%%#*}"; line="$(echo "$line" | sed 's/[[:space:]]*$//')"; [ -z "$line" ] && continue
  opt=0; [ "${line:0:1}" = "?" ] && { opt=1; line="${line:1}"; }
  src="$HOME/$line"; dst="home/$line"
  if [ ! -e "$src" ]; then [ $opt = 1 ] || { echo "missing: ~/$line"; missing=1; }; continue; fi
  mkdir -p "$(dirname "$dst")"; rm -rf "$dst"
  cp -a "$src" "$dst"
done < manifest.txt
# don't keep caches / compiled stuff
find home -name "__pycache__" -prune -exec rm -rf {} + 2>/dev/null || true
echo "saved into $(pwd)/home"; [ $missing = 0 ] || echo "(some files were missing, see above)"
