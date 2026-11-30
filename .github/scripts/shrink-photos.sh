#!/usr/bin/env bash
# Shrink trip photos in place: at most 1600 px on the long side, turned upright, and with the
# hidden camera data (GPS position, phone model, time) removed. The colour profile is kept.
# A photo that is already small and already clean is left untouched, so running this twice changes nothing.
set -euo pipefail
MAX=${MAX:-1600}
ROOT=${1:-mountaineering}

# iPhone HEIC/HEIF photos do not display in most browsers: turn each into a JPEG of the same name,
# delete the original, and point any notes file in the trip folder at the new name.
if convert -list format | grep -qi '^ *HEIC'; then
  find "$ROOT" -path '*/photos/*' -type f \( -iname '*.heic' -o -iname '*.heif' \) -print0 |
  while IFS= read -r -d '' f; do
    out="${f%.*}.jpg"
    # the HEIC reader already turns the photo upright, so no -auto-orient here
    convert "$f[0]" -resize "${MAX}x${MAX}>" +profile '!icc,*' -quality 82 "$out"
    rm "$f"
    old=$(basename "$f") new=$(basename "$out")
    for n in "$(dirname "$(dirname "$f")")"/notes*.md; do
      [ -f "$n" ] && OLD="$old" NEW="$new" perl -pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/g' "$n"
    done
    echo "converted: $f -> $out ($(identify -format '%wx%h' "$out"), $(du -h "$out" | cut -f1))"
  done
else
  echo "warning: this ImageMagick cannot read HEIC; HEIC photos are left as they are" >&2
fi

find "$ROOT" -path '*/photos/*' -type f \
  \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 |
while IFS= read -r -d '' f; do
  read -r w h < <(identify -format '%w %h\n' "$f[0]")
  exif=$(identify -format '%[EXIF:*]' "$f[0]" 2>/dev/null | head -c 1)
  if [ "$w" -gt "$MAX" ] || [ "$h" -gt "$MAX" ] || [ -n "$exif" ]; then
    mogrify -auto-orient -resize "${MAX}x${MAX}>" +profile '!icc,*' -quality 82 "$f"
    echo "shrunk: $f (${w}x${h} -> $(identify -format '%wx%h' "$f[0]"), $(du -h "$f" | cut -f1))"
  fi
done
