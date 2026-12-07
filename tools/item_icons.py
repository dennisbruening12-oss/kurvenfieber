"""Zeichnet die Geschenk-Symbole (256 px, transparent) nach assets/ui/items/<item>.png.
Eigene Vektor-Zeichnungen, keine fremden Vorlagen. Aufruf: python3 tools/item_icons.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

S = 4 * 256  # 4-fach überabgetastet, dann verkleinert (Kantenglättung)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "items")
C = S / 2

def P(x, y):  # Koordinaten in 0..1 -> Pixel
    return (x * S, y * S)

def badge(col_a, col_b):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # weicher Schatten
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([S*0.07, S*0.1, S*0.95, S*0.98], fill=(0, 0, 0, 110))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S * 0.03)))
    # Verlaufs-Kreis
    grad = Image.new("RGBA", (S, S))
    gd = ImageDraw.Draw(grad)
    for y in range(S):
        t = y / S
        c = tuple(int(col_a[i] * (1 - t) + col_b[i] * t) for i in range(3)) + (255,)
        gd.line([(0, y), (S, y)], fill=c)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([S*0.06, S*0.06, S*0.94, S*0.94], fill=255)
    img.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.ellipse([S*0.06, S*0.06, S*0.94, S*0.94], outline=(255, 255, 255, 235), width=int(S*0.035))
    # Glanzlicht oben
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse([S*0.18, S*0.1, S*0.82, S*0.46], fill=(255, 255, 255, 55))
    img.alpha_composite(hl.filter(ImageFilter.GaussianBlur(S * 0.02)))
    return img, d

W = (255, 255, 255, 255)
D = (30, 30, 36, 255)

def poly(d, pts, fill=W, outline=None, w=0):
    d.polygon([P(*p) for p in pts], fill=fill, outline=outline, width=w)

def rakete(d):
    poly(d, [(0.5, 0.16), (0.6, 0.32), (0.6, 0.66), (0.4, 0.66), (0.4, 0.32)])
    poly(d, [(0.4, 0.5), (0.28, 0.7), (0.4, 0.66)]); poly(d, [(0.6, 0.5), (0.72, 0.7), (0.6, 0.66)])
    d.ellipse([*P(0.45, 0.36), *P(0.55, 0.46)], fill=(40, 120, 220, 255))
    poly(d, [(0.42, 0.68), (0.5, 0.86), (0.58, 0.68)], fill=(255, 200, 60, 255))

def oel(d):
    poly(d, [(0.5, 0.18), (0.68, 0.5), (0.32, 0.5)], fill=D)
    d.ellipse([*P(0.31, 0.38), *P(0.69, 0.76)], fill=D)
    d.ellipse([*P(0.4, 0.48), *P(0.47, 0.56)], fill=(255, 255, 255, 140))
    d.ellipse([*P(0.2, 0.74), *P(0.8, 0.86)], fill=(20, 20, 24, 220))

def turbo(d, n=1):
    for k in range(n):
        o = (k - (n - 1) / 2) * 0.13
        poly(d, [(0.3 + o, 0.3), (0.48 + o, 0.5), (0.3 + o, 0.7), (0.38 + o, 0.7), (0.56 + o, 0.5), (0.38 + o, 0.3)])
    if n == 1:
        poly(d, [(0.5, 0.3), (0.68, 0.5), (0.5, 0.7), (0.58, 0.7), (0.76, 0.5), (0.58, 0.3)])

def schild(d):
    poly(d, [(0.5, 0.18), (0.76, 0.28), (0.72, 0.58), (0.5, 0.82), (0.28, 0.58), (0.24, 0.28)])
    poly(d, [(0.5, 0.26), (0.68, 0.33), (0.65, 0.56), (0.5, 0.73)], fill=(200, 230, 255, 255))

def mine(d):
    d.ellipse([*P(0.3, 0.32), *P(0.7, 0.72)], fill=D)
    for a in range(8):
        r = a * math.pi / 4
        x, y = 0.5 + math.cos(r) * 0.27, 0.52 + math.sin(r) * 0.27
        d.ellipse([*P(x - 0.04, y - 0.04), *P(x + 0.04, y + 0.04)], fill=D)
    d.ellipse([*P(0.46, 0.44), *P(0.54, 0.52)], fill=(255, 60, 40, 255))

def schock(d):
    poly(d, [(0.56, 0.14), (0.3, 0.54), (0.48, 0.54), (0.4, 0.86), (0.7, 0.44), (0.52, 0.44), (0.62, 0.14)])

def reparatur(d):
    # Schraubenschlüssel diagonal
    poly(d, [(0.34, 0.74), (0.62, 0.46), (0.68, 0.52), (0.4, 0.8)])
    d.ellipse([*P(0.56, 0.2), *P(0.82, 0.46)], fill=W)
    poly(d, [(0.66, 0.2), (0.74, 0.28), (0.66, 0.36), (0.58, 0.28)], fill=(0, 0, 0, 0))
    d.ellipse([*P(0.26, 0.7), *P(0.38, 0.82)], fill=W)

def kanister(d):
    d.rounded_rectangle([*P(0.3, 0.28), *P(0.7, 0.82)], radius=S * 0.05, fill=W)
    d.rounded_rectangle([*P(0.36, 0.2), *P(0.5, 0.3)], radius=S * 0.02, fill=W)
    poly(d, [(0.5, 0.38), (0.6, 0.56), (0.4, 0.56)], fill=(220, 120, 20, 255))
    d.ellipse([*P(0.4, 0.48), *P(0.6, 0.7)], fill=(220, 120, 20, 255))

def nagelband(d):
    d.rounded_rectangle([*P(0.18, 0.6), *P(0.82, 0.7)], radius=S * 0.03, fill=W)
    for k in range(6):
        x = 0.24 + k * 0.105
        poly(d, [(x - 0.04, 0.6), (x, 0.36), (x + 0.04, 0.6)])

def nebel(d):
    for (x, y, r) in [(0.38, 0.55, 0.15), (0.55, 0.45, 0.18), (0.66, 0.6, 0.13), (0.5, 0.64, 0.14)]:
        d.ellipse([*P(x - r, y - r), *P(x + r, y + r)], fill=(235, 238, 242, 255))

def feder(d):
    pts = []
    for i in range(121):
        t = i / 120
        pts.append(P(0.5 + math.sin(t * math.pi * 8) * 0.17, 0.74 - t * 0.48))
    d.line(pts, fill=W, width=int(S * 0.045), joint="curve")
    d.rounded_rectangle([*P(0.28, 0.74), *P(0.72, 0.8)], radius=S * 0.02, fill=W)
    poly(d, [(0.5, 0.12), (0.6, 0.24), (0.4, 0.24)])

def magnet(d):
    d.arc([*P(0.28, 0.2), *P(0.72, 0.64)], 180, 360, fill=(230, 50, 40, 255), width=int(S * 0.11))
    d.rectangle([*P(0.28, 0.42), *P(0.39, 0.66)], fill=(230, 50, 40, 255))
    d.rectangle([*P(0.61, 0.42), *P(0.72, 0.66)], fill=(230, 50, 40, 255))
    d.rectangle([*P(0.28, 0.66), *P(0.39, 0.78)], fill=W)
    d.rectangle([*P(0.61, 0.66), *P(0.72, 0.78)], fill=W)

def jagd(d):
    # Fadenkreuz mit Rakete: zielt auf den Führenden
    R = (255, 70, 60, 255)
    d.ellipse([*P(0.2, 0.2), *P(0.8, 0.8)], outline=W, width=int(S * 0.035))
    for (x0, y0, x1, y1) in [(0.5, 0.12, 0.5, 0.3), (0.5, 0.7, 0.5, 0.88), (0.12, 0.5, 0.3, 0.5), (0.7, 0.5, 0.88, 0.5)]:
        d.line([P(x0, y0), P(x1, y1)], fill=W, width=int(S * 0.035))
    poly(d, [(0.5, 0.3), (0.57, 0.4), (0.57, 0.6), (0.43, 0.6), (0.43, 0.4)], fill=W)
    poly(d, [(0.43, 0.5), (0.36, 0.63), (0.43, 0.6)], fill=W); poly(d, [(0.57, 0.5), (0.64, 0.63), (0.57, 0.6)], fill=W)
    d.ellipse([*P(0.47, 0.41), *P(0.53, 0.47)], fill=R)
    poly(d, [(0.45, 0.61), (0.5, 0.72), (0.55, 0.61)], fill=(255, 200, 60, 255))

def geist(d):
    # Geist mit gewelltem Saum
    pts = [P(0.28, 0.48)]
    for i in range(31):
        a = math.pi + i / 30 * math.pi
        pts.append(P(0.5 + math.cos(a) * 0.22, 0.48 + math.sin(a) * 0.26))
    for i in range(7):
        x = 0.72 - i * (0.44 / 6)
        pts.append(P(x, 0.78 if i % 2 == 0 else 0.7))
    d.polygon(pts, fill=(245, 248, 255, 255))
    d.ellipse([*P(0.39, 0.4), *P(0.46, 0.5)], fill=D)
    d.ellipse([*P(0.54, 0.4), *P(0.61, 0.5)], fill=D)
    d.ellipse([*P(0.46, 0.56), *P(0.54, 0.63)], fill=D)

ITEMS = {
    "rakete": ((255, 110, 70), (200, 30, 40), rakete),
    "oel": ((150, 150, 160), (60, 60, 70), oel),
    "turbo": ((255, 190, 60), (240, 110, 20), lambda d: turbo(d, 1)),
    "turbo3": ((255, 150, 40), (220, 60, 20), lambda d: turbo(d, 3)),
    "schild": ((90, 190, 255), (30, 90, 210), schild),
    "mine": ((255, 120, 100), (150, 30, 40), mine),
    "schock": ((180, 120, 255), (90, 40, 200), schock),
    "reparatur": ((120, 220, 140), (30, 140, 70), reparatur),
    "kanister": ((255, 200, 80), (210, 130, 20), kanister),
    "nagelband": ((170, 175, 185), (80, 85, 95), nagelband),
    "nebel": ((150, 165, 185), (70, 85, 110), nebel),
    "feder": ((120, 230, 230), (20, 150, 160), feder),
    "magnet": ((120, 140, 255), (40, 50, 170), magnet),
    "jagd": ((255, 90, 90), (150, 20, 50), jagd),
    "geist": ((170, 150, 230), (70, 50, 140), geist),
}

os.makedirs(OUT, exist_ok=True)
for name, (a, b, fn) in ITEMS.items():
    img, d = badge(a, b)
    # Glyphe mit dunklem Rand: erst auf eigene Ebene zeichnen, Kontur per Dilatation
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fn(ImageDraw.Draw(g))
    edge = g.split()[3].filter(ImageFilter.MaxFilter(int(S * 0.02) | 1))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste((20, 20, 28, 170), (0, 0), edge)
    img.alpha_composite(out)
    img.alpha_composite(g)
    img.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
print("ok", len(ITEMS))
