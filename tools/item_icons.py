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


# ---- neue Gadgets (20.12.)
from PIL import ImageFont
FONT = os.path.join(os.path.dirname(__file__), "..", "assets", "fonts", "SairaSemiCondensed-Bold.ttf")

def text(d, x, y, t, size, fill=W):
    f = ImageFont.truetype(FONT, int(S * size))
    d.text(P(x, y), t, font=f, fill=fill, anchor="mm")

def komet(d):
    for k, (y, ln) in enumerate([(0.42, 0.36), (0.52, 0.44), (0.62, 0.34)]):
        d.line([P(0.62 - ln, y + 0.06), P(0.56, y)], fill=(255, 230, 160, 255), width=int(S * (0.05 - k * 0.008)))
    d.ellipse([*P(0.5, 0.36), *P(0.76, 0.62)], fill=W)
    d.ellipse([*P(0.56, 0.42), *P(0.7, 0.56)], fill=(255, 200, 80, 255))

def heli(d):
    d.rounded_rectangle([*P(0.18, 0.27), *P(0.82, 0.31)], radius=S * 0.02, fill=W)
    d.rectangle([*P(0.48, 0.3), *P(0.52, 0.38)], fill=W)
    d.ellipse([*P(0.3, 0.36), *P(0.66, 0.64)], fill=W)
    d.ellipse([*P(0.48, 0.42), *P(0.62, 0.54)], fill=(60, 120, 200, 255))
    poly(d, [(0.62, 0.48), (0.84, 0.45), (0.84, 0.52), (0.62, 0.56)])
    d.line([P(0.34, 0.7), P(0.64, 0.7)], fill=W, width=int(S * 0.03))
    d.line([P(0.4, 0.62), P(0.38, 0.7)], fill=W, width=int(S * 0.025))
    d.line([P(0.58, 0.62), P(0.6, 0.7)], fill=W, width=int(S * 0.025))

def fieber(d):
    R = (230, 50, 40, 255)
    d.rounded_rectangle([*P(0.44, 0.16), *P(0.56, 0.66)], radius=S * 0.06, fill=W)
    d.ellipse([*P(0.37, 0.6), *P(0.63, 0.86)], fill=W)
    d.rectangle([*P(0.475, 0.34), *P(0.525, 0.7)], fill=R)
    d.ellipse([*P(0.41, 0.64), *P(0.59, 0.82)], fill=R)
    for y in (0.26, 0.36, 0.46):
        d.line([P(0.58, y), P(0.66, y)], fill=W, width=int(S * 0.02))

def taxi(d):
    Y = (255, 210, 31, 255)
    d.rounded_rectangle([*P(0.2, 0.48), *P(0.8, 0.66)], radius=S * 0.05, fill=Y)
    poly(d, [(0.32, 0.48), (0.4, 0.36), (0.62, 0.36), (0.7, 0.48)], fill=Y)
    poly(d, [(0.37, 0.47), (0.42, 0.39), (0.5, 0.39), (0.5, 0.47)], fill=(60, 90, 130, 255))
    poly(d, [(0.53, 0.47), (0.53, 0.39), (0.6, 0.39), (0.65, 0.47)], fill=(60, 90, 130, 255))
    d.rounded_rectangle([*P(0.42, 0.25), *P(0.58, 0.34)], radius=S * 0.015, fill=W)
    text(d, 0.5, 0.296, "TAXI", 0.06, fill=D)
    for x in (0.32, 0.68):
        d.ellipse([*P(x - 0.07, 0.6), *P(x + 0.07, 0.74)], fill=D)

def boxpass(d):
    d.rounded_rectangle([*P(0.2, 0.3), *P(0.8, 0.7)], radius=S * 0.05, fill=W)
    G = (40, 160, 90, 255)
    d.line([P(0.34, 0.5), P(0.45, 0.6), P(0.66, 0.38)], fill=G, width=int(S * 0.06), joint="curve")
    d.ellipse([*P(0.15, 0.45), *P(0.25, 0.55)], fill=(0, 0, 0, 0))

def schlauch(d):
    O = (220, 120, 20, 255)
    d.rounded_rectangle([*P(0.22, 0.4), *P(0.46, 0.8)], radius=S * 0.03, fill=W)
    d.rounded_rectangle([*P(0.26, 0.34), *P(0.34, 0.41)], radius=S * 0.01, fill=W)
    d.arc([*P(0.34, 0.2), *P(0.78, 0.64)], 180, 360, fill=W, width=int(S * 0.045))
    d.line([P(0.76, 0.42), P(0.76, 0.56)], fill=W, width=int(S * 0.045))
    poly(d, [(0.76, 0.6), (0.82, 0.72), (0.7, 0.72)], fill=O)
    d.ellipse([*P(0.7, 0.66), *P(0.82, 0.78)], fill=O)

def panzer(d):
    d.rounded_rectangle([*P(0.24, 0.24), *P(0.76, 0.76)], radius=S * 0.06, fill=W)
    d.rounded_rectangle([*P(0.3, 0.3), *P(0.7, 0.7)], radius=S * 0.04, fill=(170, 176, 186, 255))
    for (x, y) in [(0.3, 0.3), (0.7, 0.3), (0.3, 0.7), (0.7, 0.7)]:
        d.ellipse([*P(x - 0.035, y - 0.035), *P(x + 0.035, y + 0.035)], fill=D)
    text(d, 0.5, 0.5, "½", 0.2, fill=D)

def emp(d):
    d.ellipse([*P(0.2, 0.2), *P(0.8, 0.8)], outline=W, width=int(S * 0.03))
    d.ellipse([*P(0.3, 0.3), *P(0.7, 0.7)], outline=(200, 230, 255, 200), width=int(S * 0.02))
    poly(d, [(0.55, 0.22), (0.36, 0.53), (0.49, 0.53), (0.43, 0.78), (0.66, 0.45), (0.52, 0.45), (0.6, 0.22)])

def sat(d):
    d.rounded_rectangle([*P(0.42, 0.18), *P(0.58, 0.34)], radius=S * 0.02, fill=W)
    d.rectangle([*P(0.2, 0.22), *P(0.4, 0.3)], fill=(90, 140, 220, 255))
    d.rectangle([*P(0.6, 0.22), *P(0.8, 0.3)], fill=(90, 140, 220, 255))
    poly(d, [(0.47, 0.34), (0.53, 0.34), (0.58, 0.7), (0.42, 0.7)], fill=(255, 140, 160, 220))
    d.ellipse([*P(0.28, 0.66), *P(0.72, 0.84)], outline=W, width=int(S * 0.03))
    d.ellipse([*P(0.44, 0.72), *P(0.56, 0.78)], fill=W)

def blitzer(d):
    d.rounded_rectangle([*P(0.26, 0.34), *P(0.74, 0.7)], radius=S * 0.04, fill=W)
    d.ellipse([*P(0.38, 0.4), *P(0.62, 0.64)], fill=D)
    d.ellipse([*P(0.44, 0.46), *P(0.56, 0.58)], fill=(120, 160, 220, 255))
    d.rectangle([*P(0.6, 0.28), *P(0.72, 0.34)], fill=W)
    for (x0, y0, x1, y1) in [(0.66, 0.24, 0.72, 0.12), (0.74, 0.27, 0.86, 0.2), (0.76, 0.33, 0.88, 0.33)]:
        d.line([P(x0, y0), P(x1, y1)], fill=(255, 240, 150, 255), width=int(S * 0.025))
    d.rectangle([*P(0.46, 0.7), *P(0.54, 0.84)], fill=W)

def heck(d):
    # Auto von oben, Schutzbogen hinten
    d.rounded_rectangle([*P(0.38, 0.18), *P(0.62, 0.6)], radius=S * 0.06, fill=W)
    d.rounded_rectangle([*P(0.42, 0.26), *P(0.58, 0.36)], radius=S * 0.02, fill=(60, 90, 130, 255))
    d.arc([*P(0.22, 0.44), *P(0.78, 0.86)], 20, 160, fill=(200, 235, 255, 255), width=int(S * 0.06))

def spiegel(d):
    d.ellipse([*P(0.28, 0.16), *P(0.72, 0.7)], fill=(170, 185, 210, 255))
    d.ellipse([*P(0.32, 0.2), *P(0.68, 0.66)], fill=(225, 235, 250, 255))
    d.line([P(0.4, 0.3), P(0.5, 0.24)], fill=W, width=int(S * 0.03))
    d.line([P(0.38, 0.42), P(0.58, 0.3)], fill=W, width=int(S * 0.02))
    d.rectangle([*P(0.47, 0.7), *P(0.53, 0.84)], fill=W)
    d.rounded_rectangle([*P(0.36, 0.82), *P(0.64, 0.86)], radius=S * 0.01, fill=W)

def koeder(d):
    G = (180, 255, 245, 150)
    d.rounded_rectangle([*P(0.14, 0.42), *P(0.52, 0.62)], radius=S * 0.04, fill=G)
    poly(d, [(0.22, 0.42), (0.28, 0.33), (0.42, 0.33), (0.47, 0.42)], fill=G)
    d.rounded_rectangle([*P(0.46, 0.46), *P(0.86, 0.68)], radius=S * 0.04, fill=W)
    poly(d, [(0.54, 0.46), (0.6, 0.36), (0.75, 0.36), (0.8, 0.46)], fill=W)
    for x in (0.56, 0.76):
        d.ellipse([*P(x - 0.05, 0.62), *P(x + 0.05, 0.72)], fill=D)

def fakebox(d):
    d.rounded_rectangle([*P(0.24, 0.3), *P(0.76, 0.8)], radius=S * 0.05, fill=(60, 220, 225, 255))
    d.rectangle([*P(0.46, 0.3), *P(0.54, 0.8)], fill=W)
    d.rectangle([*P(0.24, 0.48), *P(0.76, 0.56)], fill=W)
    d.ellipse([*P(0.36, 0.18), *P(0.5, 0.32)], outline=W, width=int(S * 0.03))
    d.ellipse([*P(0.5, 0.18), *P(0.64, 0.32)], outline=W, width=int(S * 0.03))
    text(d, 0.66, 0.68, "!", 0.26, fill=(230, 40, 40, 255))

def reifen(d):
    d.ellipse([*P(0.18, 0.18), *P(0.82, 0.82)], fill=D)
    for a in range(12):
        r = a * math.pi / 6
        x, y = 0.5 + math.cos(r) * 0.31, 0.5 + math.sin(r) * 0.31
        d.ellipse([*P(x - 0.025, y - 0.025), *P(x + 0.025, y + 0.025)], fill=(90, 90, 96, 255))
    d.ellipse([*P(0.34, 0.34), *P(0.66, 0.66)], fill=(200, 204, 212, 255))
    d.ellipse([*P(0.45, 0.45), *P(0.55, 0.55)], fill=D)

def blase(d):
    d.ellipse([*P(0.16, 0.16), *P(0.84, 0.84)], outline=W, width=int(S * 0.035))
    d.arc([*P(0.24, 0.24), *P(0.76, 0.76)], 200, 250, fill=W, width=int(S * 0.03))
    pts = []
    for i in range(10):
        r = -math.pi / 2 + i * math.pi / 5
        rr = 0.2 if i % 2 == 0 else 0.085
        pts.append((0.5 + math.cos(r) * rr, 0.52 + math.sin(r) * rr))
    poly(d, pts, fill=(255, 230, 120, 255))

def doppel(d):
    d.rounded_rectangle([*P(0.18, 0.22), *P(0.58, 0.62)], radius=S * 0.05, fill=(255, 255, 255, 160))
    d.rounded_rectangle([*P(0.42, 0.38), *P(0.82, 0.78)], radius=S * 0.05, fill=W)
    text(d, 0.62, 0.575, "2", 0.26, fill=D)

def bombe(d):
    d.ellipse([*P(0.24, 0.32), *P(0.72, 0.8)], fill=D)
    d.ellipse([*P(0.33, 0.42), *P(0.43, 0.52)], fill=(255, 255, 255, 120))
    d.rectangle([*P(0.52, 0.28), *P(0.62, 0.38)], fill=D)
    d.line([P(0.57, 0.28), P(0.62, 0.2), P(0.7, 0.18)], fill=W, width=int(S * 0.025))
    for r in range(6):
        a = r * math.pi / 3
        d.line([P(0.72, 0.16), P(0.72 + math.cos(a) * 0.07, 0.16 + math.sin(a) * 0.07)], fill=(255, 200, 60, 255), width=int(S * 0.02))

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
    "komet": ((255, 180, 80), (220, 70, 30), komet),
    "heli": ((120, 190, 255), (40, 90, 180), heli),
    "fieber": ((255, 130, 90), (200, 40, 50), fieber),
    "taxi": ((70, 70, 80), (20, 20, 28), taxi),
    "boxpass": ((110, 230, 160), (30, 140, 90), boxpass),
    "schlauch": ((255, 190, 80), (200, 110, 20), schlauch),
    "panzer": ((170, 180, 195), (70, 78, 92), panzer),
    "emp": ((110, 180, 255), (30, 70, 190), emp),
    "sat": ((255, 90, 120), (140, 20, 60), sat),
    "blitzer": ((240, 245, 255), (120, 130, 150), blitzer),
    "heck": ((110, 200, 255), (30, 100, 200), heck),
    "spiegel": ((200, 210, 235), (90, 100, 130), spiegel),
    "koeder": ((100, 230, 220), (20, 130, 140), koeder),
    "fakebox": ((255, 110, 90), (170, 30, 40), fakebox),
    "reifen": ((210, 160, 110), (120, 80, 50), reifen),
    "blase": ((200, 150, 255), (110, 50, 200), blase),
    "doppel": ((255, 220, 100), (220, 150, 20), doppel),
    "bombe": ((255, 110, 80), (180, 40, 30), bombe),
}
import sys
ONLY = sys.argv[1:]   # z. B. "python3 tools/item_icons.py komet heli" zeichnet nur diese

os.makedirs(OUT, exist_ok=True)
for name, (a, b, fn) in ITEMS.items():
    if ONLY and name not in ONLY:
        continue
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
