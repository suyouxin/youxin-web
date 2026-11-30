#!/usr/bin/env python3
"""Turn iPhone HEIC/HEIF photos in trip photos/ folders into JPEGs of the same name, at most MAX px on the long side.
The original is deleted and any notes*.md in the trip folder is pointed at the new name. Needs: pip install pillow-heif
(the system image tools are too old to read photos from recent iPhones)."""
import os, sys, glob
from PIL import Image, ImageOps
import pillow_heif

pillow_heif.register_heif_opener()
MAX = int(os.environ.get("MAX", "1600"))
root = sys.argv[1] if len(sys.argv) > 1 else "mountaineering"
for dirpath, _, files in os.walk(root):
    if os.path.basename(dirpath) != "photos":
        continue
    for name in sorted(files):
        stem, ext = os.path.splitext(name)
        if ext.lower() not in (".heic", ".heif"):
            continue
        src, new = os.path.join(dirpath, name), stem + ".jpg"
        try:
            im = Image.open(src)
            icc = im.info.get("icc_profile")
            im = ImageOps.exif_transpose(im).convert("RGB")
            im.thumbnail((MAX, MAX), Image.LANCZOS)
            # saved without the camera data (GPS position, phone model, time); the colour profile is kept
            im.save(os.path.join(dirpath, new), "JPEG", quality=82, optimize=True, **({"icc_profile": icc} if icc else {}))
        except Exception as e:
            print("warning: could not convert %s: %s" % (src, e), file=sys.stderr)
            continue
        os.remove(src)
        for notes in glob.glob(os.path.join(os.path.dirname(dirpath), "notes*.md")):
            t = open(notes, encoding="utf-8").read()
            if name in t:
                open(notes, "w", encoding="utf-8").write(t.replace(name, new))
        print("converted: %s -> %s (%dx%d, %d KB)" % (src, new, im.width, im.height, os.path.getsize(os.path.join(dirpath, new)) // 1024))
