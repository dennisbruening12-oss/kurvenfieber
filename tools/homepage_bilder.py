#!/usr/bin/env python3
"""Streckenbilder der Homepage aus den Ladebildern des stilisierten Looks schneiden.

Aufruf im Projekt-Root:  python3 tools/homepage_bilder.py [strecke ...]
Ohne Argument: alle Strecken, für die ein Ladebild assets/ui/stil/lade_<id>_<n>.jpg existiert.
Ziel: homepage/public/assets/img/strecke_<id>.jpg (Hauptstadt: strecke_hauptstadt_breit.jpg).
"""
import os
import sys

from PIL import Image

# Welches Ladebild (Nummer) und welcher Bildausschnitt (0 = oben, 1 = unten)
WAHL = {
    "kueste": (1, 0.62),
    "innenstadt": (1, 0.55),
    "hauptstadt": (1, 0.35),
    "hafen": (1, 0.3),
    "felsenschlucht": (1, 0.3),
    "altstadt": (1, 0.4),
    "gipfelsturm": (2, 0.5),   # Eishöhle, sonst zu ähnlich wie Bergdorf
}
STANDARD = (1, 0.55)
ALLE = ["bergdorf", "waldpass", "felsenschlucht", "kueste", "hafen", "autobahn",
        "altstadt", "innenstadt", "gipfelsturm", "hauptstadt"]
QUELLE = "assets/ui/stil/lade_%s_%d.jpg"
ZIEL = "homepage/public/assets/img/"


def schneiden(im: Image.Image, breite: int, hoehe: int, y: float) -> Image.Image:
    w, h = im.size
    ch = int(w * hoehe / breite)
    top = int((h - ch) * y)
    return im.crop((0, top, w, top + ch)).resize((breite, hoehe), Image.LANCZOS)


def main() -> None:
    ids = sys.argv[1:] or ALLE
    for tid in ids:
        n, y = WAHL.get(tid, STANDARD)
        src = QUELLE % (tid, n)
        if not os.path.exists(src):
            print("übersprungen (kein Ladebild):", tid)
            continue
        im = Image.open(src).convert("RGB")
        if tid == "hauptstadt":
            out, size = ZIEL + "strecke_hauptstadt_breit.jpg", (1920, 660)
        else:
            out, size = ZIEL + "strecke_%s.jpg" % tid, (1200, 534)
        schneiden(im, size[0], size[1], y).save(out, quality=82, optimize=True, progressive=True)
        print("neu:", out, "aus", src)


if __name__ == "__main__":
    main()
