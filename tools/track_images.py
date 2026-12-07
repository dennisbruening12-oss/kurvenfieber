"""Streckenbilder aus Screenshots (/tmp/ts_<n>.png) -> assets/ui/tracks/<n>.jpg (Menü, Siegerehrung)
und assets/ui/loading_<id>.jpg mit Logo (Ladebildschirm). Aufruf: python3 tools/track_images.py [quellordner]"""
import json, os, sys
from PIL import Image, ImageFilter
R = os.path.join(os.path.dirname(__file__), "..")
src = sys.argv[1] if len(sys.argv) > 1 else "/tmp"
tracks = json.load(open(os.path.join(R, "data/tracks.json")))
tracks = tracks if isinstance(tracks, list) else tracks.get("tracks", tracks)
logo = Image.open(os.path.join(R, "assets/ui/logo.png")).convert("RGBA")
lw = 560
logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
os.makedirs(os.path.join(R, "assets/ui/tracks"), exist_ok=True)
for i, t in enumerate(tracks):
    p = os.path.join(src, "ts_%d.png" % i)
    if not os.path.exists(p):
        continue
    im = Image.open(p).convert("RGB").resize((1280, 720), Image.LANCZOS)
    im.save(os.path.join(R, "assets/ui/tracks/%d.jpg" % i), quality=88)
    ld = im.convert("RGBA")
    # weicher Schatten unter dem Logo
    sh = Image.new("RGBA", ld.size, (0, 0, 0, 0))
    a = logo.split()[3].point(lambda v: v * 0.6)
    sh.paste((0, 0, 0, 255), (64, 52), a)
    ld.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    ld.alpha_composite(logo, (60, 44))
    ld.convert("RGB").save(os.path.join(R, "assets/ui/loading_%s.jpg" % t["id"]), quality=88)
    print(i, t["id"])
