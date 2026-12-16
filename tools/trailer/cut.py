import sys, os, math, subprocess, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W, H, FPS = 1080, 1920, 30
F = '/home/user/kurvenfieber/assets/fonts/'
fr = lambda s: ImageFont.truetype(F + 'RacingSansOne-Regular.ttf', s)
fb = lambda s: ImageFont.truetype(F + 'SairaSemiCondensed-Bold.ttf', s)
plan = json.load(open(sys.argv[1]))
out = sys.argv[2]
SEG = plan['segments']   # [{shot, start, n, text, sub, hud}]


def ease(x):
    x = max(0, min(1, x)); return 1 - (1 - x) ** 3


def back(x):
    x = max(0, min(1, x)); c = 1.7; return 1 + (c + 1) * (x - 1) ** 3 + c * (x - 1) ** 2


_cache = {}


def text_img(txt, font, fill, stroke=8, sc=(10, 10, 20)):
    key = (txt, font.path, font.size, fill)
    if key in _cache:
        return _cache[key]
    d = ImageDraw.Draw(Image.new('RGBA', (1, 1)))
    b = d.textbbox((0, 0), txt, font=font, stroke_width=stroke)
    im = Image.new('RGBA', (b[2] - b[0] + 40, b[3] - b[1] + 40), (0, 0, 0, 0))
    sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((20 - b[0] + 6, 20 - b[1] + 8), txt, font=font, fill=(0, 0, 0, 170), stroke_width=stroke, stroke_fill=(0, 0, 0, 170))
    sh = sh.filter(ImageFilter.GaussianBlur(6))
    ImageDraw.Draw(im).text((20 - b[0], 20 - b[1]), txt, font=font, fill=fill, stroke_width=stroke, stroke_fill=sc)
    sh.alpha_composite(im)
    _cache[key] = sh
    return sh


def paste(base, im, cx, cy, a=1.0, s=1.0):
    if a <= 0.01:
        return
    if abs(s - 1) > 0.01:
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.BILINEAR)
    if a < 0.99:
        r = np.array(im); r[..., 3] = (r[..., 3] * a).astype(np.uint8); im = Image.fromarray(r)
    base.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def bar(base, x, y, label, val, col, a, blink=False, t=0.0):
    if a <= 0.01:
        return
    lay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    w, h = 400, 34
    d.rounded_rectangle((x - 8, y - 56, x + w + 8, y + h + 8), 14, fill=(8, 12, 22, 170))
    d.text((x, y - 50), label, font=fb(36), fill=(255, 255, 255, 255))
    d.rounded_rectangle((x, y, x + w, y + h), 10, fill=(40, 45, 60, 255))
    c = col
    if blink and math.sin(t * 18) > 0:
        c = (255, 255, 255)
    if val > 0.01:
        d.rounded_rectangle((x, y, x + int(w * val), y + h), 10, fill=c + (255,))
    r = np.array(lay); r[..., 3] = (r[..., 3] * a).astype(np.uint8)
    base.alpha_composite(Image.fromarray(r))


# Gesamtzeitleiste
t0 = 0.0
for sg in SEG:
    sg['t0'] = t0
    t0 += sg['n'] / FPS
TOTAL = t0
print('Gameplay', TOTAL, 's')
enc = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
                        '-c:v', 'libx264', '-preset', 'slow', '-crf', '16', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
for si, sg in enumerate(SEG):
    for j in range(sg['n']):
        t = j / FPS
        gt = sg['t0'] + t
        fn = '/tmp/shots/%s/f%08d.png' % (sg['shot'], sg['start'] + j)
        im = Image.open(fn).convert('RGB').resize((W, H), Image.LANCZOS)
        # leichter Kino-Look: Kontrast + Vignette
        base = im.convert('RGBA')
        # kurzer Weißblitz am Schnitt
        if si > 0 and t < 0.1 and sg.get('flash', True):
            base = Image.blend(base, Image.new('RGBA', (W, H), (255, 255, 255, 255)), 0.35 * (1 - t / 0.1))
        # Haupttext
        if sg.get('text'):
            p = (t - 0.05) / 0.3
            s = 0.6 + 0.4 * back(p) if p < 1 else 1.0 + 0.015 * t
            a = ease(p * 2) * (1 - ease((t - (sg['n'] / FPS - 0.15)) / 0.15))
            col = tuple(sg.get('col', (255, 255, 255)))
            ty = sg.get('ty', 330)
            lines = sg['text'].split('|')
            for li, ln in enumerate(lines):
                ti = text_img(ln, fr(sg.get('size', 118)), col + (255,))
                paste(base, ti, W / 2, ty + li * sg.get('size', 118) * 1.05, a, s)
            if sg.get('sub'):
                p2 = (t - 0.25) / 0.3
                ti = text_img(sg['sub'], fb(58), (255, 220, 120, 255), 6)
                paste(base, ti, W / 2, ty + len(lines) * sg.get('size', 118) * 1.05 + 10, ease(p2) * a, 1)
        # Sprit/Schaden-Anzeige
        hud = sg.get('hud')
        if hud:
            ha = ease(t / 0.2) * (1 - ease((t - (sg['n'] / FPS - 0.15)) / 0.15))
            k = t / (sg['n'] / FPS)
            if hud == 'drain':
                fuel = 0.35 - 0.27 * k; dmg = 0.72
            elif hud == 'dmg':
                fuel = 0.55; dmg = min(0.8, 0.25 + 1.6 * k)
            else:  # 'refill': Tank und Schaden im Stopp füllen
                rk = max(0, min(1, (gt - sg['t0'] - sg.get('fill0', 1.5)) / sg.get('filld', 2.2)))
                fuel = 0.08 + 0.92 * rk; dmg = 0.72 * (1 - rk)
            yy = 1230
            bar(base, 60, yy, 'SPRIT', fuel, (255, 70, 50) if fuel < 0.25 else (80, 220, 110), ha, fuel < 0.25, t)
            bar(base, 60, yy + 130, 'SCHADEN', dmg, (255, 150, 40) if dmg > 0.4 else (120, 180, 255), ha, dmg > 0.6, t + 0.1)
        enc.stdin.write(base.convert('RGB').tobytes())
    print('seg', sg['shot'], 'ok', flush=True)
enc.stdin.close(); enc.wait()
