"""Download CC0 1K texture sets from Poly Haven into assets/textures/<id>/ (albedo, OpenGL normal, roughness).

    python tools/fetch_textures.py                # every set in SETS
    python tools/fetch_textures.py wood_floor ... # just these

Sets marked "grey" also get a greyscale albedo normalised to a light mid-tone (<id>_grey.jpg) so the game can tint
one scan to any colour. Already-downloaded files are skipped. Poly Haven assets are CC0 (public domain).
"""
import io
import json
import os
import sys
import urllib.request

from PIL import Image, ImageOps, ImageStat

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")
UA = {"User-Agent": "toybox-texture-fetch"}

# id -> make a tintable grey albedo too
SETS = {
    # bedroom
    "wood_floor": False,
    "oak_veneer_01": False,
    "fine_grained_wood": False,
    "wood_table_001": False,
    "white_plaster_02": True,
    "painted_plaster_wall": True,
    "white_planks_clean": True,
    "polar_fleece": True,
    "cotton_jersey": True,
    "rough_linen": True,
    "denim_fabric": True,
    "knitted_fleece": True,
    "rock_04": False,
    "metal_plate": True,
}


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r:
        return r.read()


def fetch(tid: str, grey: bool) -> None:
    out = os.path.join(ROOT, tid)
    os.makedirs(out, exist_ok=True)
    files = json.loads(get("https://api.polyhaven.com/files/" + tid))
    want = {"diff": "Diffuse", "nor": "nor_gl", "rough": "Rough"}
    for short, key in want.items():
        dest = os.path.join(out, "%s_%s.jpg" % (tid, short))
        if os.path.exists(dest):
            continue
        entry = files.get(key, {}).get("1k", {}).get("jpg")
        if entry is None:
            print("  %s: no %s" % (tid, key))
            continue
        data = get(entry["url"])
        Image.open(io.BytesIO(data)).verify()  # it really is an image
        with open(dest, "wb") as f:
            f.write(data)
        print("  %s %s %d KB" % (tid, short, len(data) // 1024))
    if grey:
        dest = os.path.join(out, "%s_grey.jpg" % tid)
        src = os.path.join(out, "%s_diff.jpg" % tid)
        if os.path.exists(src) and not os.path.exists(dest):
            g = ImageOps.grayscale(Image.open(src))
            mean = ImageStat.Stat(g).mean[0]
            g = g.point(lambda v: max(0, min(255, int(v * 200.0 / max(1.0, mean)))))
            g.convert("RGB").save(dest, quality=90)
            print("  %s grey" % tid)


if __name__ == "__main__":
    ids = sys.argv[1:] or list(SETS)
    for t in ids:
        print(t)
        fetch(t, SETS.get(t, False))
