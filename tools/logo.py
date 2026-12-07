"""Logo-Schriftzug KURVENFIEBER (eigene Gestaltung, Schrift Exo 2 / OFL) -> assets/ui/logo.png (2048 px breit, transparent)."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.join(os.path.dirname(__file__), "..")
F = os.path.join(R, "assets/fonts/Exo2-ExtraBold.ttf")
W, H = 2600, 760
font = ImageFont.truetype(F, 330)
txt = "KURVENFIEBER"
# Text-Maske
m = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(m)
bb = d.textbbox((0, 0), txt, font=font)
tw, th = bb[2] - bb[0], bb[3] - bb[1]
ox, oy = (W - tw) // 2 - bb[0], 180 - bb[1]
d.text((ox, oy), txt, font=font, fill=255)
# kursiv (Tempo): scheren
m = m.transform((W, H), Image.AFFINE, (1, 0.22, -0.22 * (180 + th * 0.5), 0, 1, 0), resample=Image.BICUBIC)
# Verlauf Gelb -> Orange -> Rot
grad = Image.new("RGBA", (W, H))
gd = ImageDraw.Draw(grad)
for y in range(H):
    t = min(1.0, max(0.0, (y - 180) / th))
    a = (255, 214, 64); b = (255, 128, 31); c = (229, 72, 47)
    col = tuple(int(a[i] * (1 - t) * 2 + b[i] * (t * 2)) if t < 0.5 else int(b[i] * (2 - 2 * t) + c[i] * (2 * t - 1)) for i in range(3)) if False else None
    if t < 0.5:
        u = t * 2; col = tuple(int(a[i] * (1 - u) + b[i] * u) for i in range(3))
    else:
        u = (t - 0.5) * 2; col = tuple(int(b[i] * (1 - u) + c[i] * u) for i in range(3))
    gd.line([(0, y), (W, y)], fill=col + (255,))
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
# Schatten und dunkler Rand
sh = m.filter(ImageFilter.MaxFilter(25))
shadow = Image.new("RGBA", (W, H), (10, 12, 20, 0))
shadow.putalpha(sh.filter(ImageFilter.GaussianBlur(6)))
out.alpha_composite(shadow, (10, 16))
edge = Image.new("RGBA", (W, H), (16, 18, 28, 255))
edge.putalpha(m.filter(ImageFilter.MaxFilter(15)))
out.alpha_composite(edge)
fill = grad.copy(); fill.putalpha(m)
out.alpha_composite(fill)
# Glanzstreifen oben in den Buchstaben
hl = Image.new("L", (W, H), 0)
ImageDraw.Draw(hl).rectangle([0, 180, W, 180 + th * 0.32], fill=90)
hl = Image.composite(hl, Image.new("L", (W, H), 0), m)
white = Image.new("RGBA", (W, H), (255, 255, 255, 0)); white.putalpha(hl)
out.alpha_composite(white)
# Tempo-Streifen unter dem Schriftzug (rot, weiß, rot)
dd = ImageDraw.Draw(out)
y0 = 180 + th + 40
x0 = (W - tw) // 2 + 60
for i, (col, w) in enumerate([((229, 72, 47, 255), 0.62), ((255, 255, 255, 255), 0.46), ((255, 128, 31, 255), 0.3)]):
    yy = y0 + i * 30
    dd.polygon([(x0 + 40 - i * 10, yy), (x0 + tw * w, yy), (x0 + tw * w - 18, yy + 16), (x0 + 22 - i * 10, yy + 16)], fill=col)
out = out.crop(out.getbbox())
pad = Image.new("RGBA", (out.width + 40, out.height + 40), (0, 0, 0, 0)); pad.alpha_composite(out, (20, 20))
pad.save(os.path.join(R, "assets/ui/logo.png"))
print(pad.size)
