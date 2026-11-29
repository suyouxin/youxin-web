#!/usr/bin/env bash
# Shrink trip photos in place: at most 1600 px on the long side, turned upright, and with the
# hidden camera data (GPS position, phone model, time) removed. The colour profile is kept.
# A photo that is already small and already clean is left untouched, so running this twice changes nothing.
set -euo pipefail
MAX=${MAX:-1600}
find "${1:-mountaineering}" -path '*/photos/*' -type f \
  \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 |
while IFS= read -r -d '' f; do
  read -r w h < <(identify -format '%w %h\n' "$f[0]")
  exif=$(identify -format '%[EXIF:*]' "$f[0]" 2>/dev/null | head -c 1)
  if [ "$w" -gt "$MAX" ] || [ "$h" -gt "$MAX" ] || [ -n "$exif" ]; then
    mogrify -auto-orient -resize "${MAX}x${MAX}>" +profile '!icc,*' -quality 82 "$f"
    echo "shrunk: $f (${w}x${h} -> $(identify -format '%wx%h' "$f[0]"), $(du -h "$f" | cut -f1))"
  fi
done
