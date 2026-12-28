# Makes the aged sheets the morning paper is printed on, wide and upright, at three times
# the game's size: python tools/newspaper.py (needs Pillow)
import random, os
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageOps
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "paper")
T = 3
SIZES = {"wide": (600 * T, 344 * T), "tall": (284 * T, 522 * T)}

def hexa(c): return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
def cloud(size, cell, soft=1.0):
    """Soft blotches, 0..255 round 128."""
    small = (max(2, size[0] // cell), max(2, size[1] // cell))
    n = Image.effect_noise(small, 90).filter(ImageFilter.GaussianBlur(soft))
    n = ImageOps.autocontrast(n)
    return n.resize(size, Image.BICUBIC)
def ink(img, mask, col, much=1.0):
    """Lays a colour on through a mask."""
    return Image.composite(Image.new("RGB", img.size, hexa(col)), img, mask.point(lambda v: int(v * much)))
def grain(img, sigma, much):
    n = Image.effect_noise(img.size, sigma)
    return Image.blend(img, ImageChops.overlay(img, Image.merge("RGB", (n, n, n))), much)
def fibres(img, rng, n, cols, much=0.35):
    m = {c: Image.new("L", img.size, 0) for c in cols}
    for _ in range(n):
        d = ImageDraw.Draw(m[rng.choice(cols)])
        x, y, a = rng.uniform(0, img.width), rng.uniform(0, img.height), rng.uniform(0, 6.3)
        pts = [(x, y)]
        for _ in range(rng.randint(3, 8)):
            a += rng.uniform(-0.5, 0.5); x += math.cos(a) * 5; y += math.sin(a) * 5; pts.append((x, y))
        d.line(pts, fill=rng.randint(90, 255), width=rng.choice([1, 1, 2]))
    for c in cols: img = ink(img, m[c], c, much)
    return img
def edges(size, deep, rough):
    """How near the edge: 255 at the rim, 0 inside."""
    m = Image.new("L", size, 255)
    ImageDraw.Draw(m).rectangle((deep, deep, size[0] - deep, size[1] - deep), fill=0)
    m = m.filter(ImageFilter.GaussianBlur(deep * 0.7))
    return ImageChops.multiply(m, cloud(size, rough).point(lambda v: 90 + int(v * 0.65)))
def crease(img, at, down, much):
    """A fold: a dark line with a light one beside it, and a soft shadow."""
    m = Image.new("L", img.size, 0); l = Image.new("L", img.size, 0)
    for k, v in ((m, 0), (l, 3)):
        box = (at + v, 0, at + v + 2, img.height) if down else (0, at + v, img.width, at + v + 2)
        ImageDraw.Draw(k).rectangle(box, fill=255)
    soft = m.filter(ImageFilter.GaussianBlur(14)).point(lambda v: min(255, v * 5))
    worn = cloud(img.size, 24)
    img = ink(img, soft, "6b5530", much * 0.45)
    img = ink(img, ImageChops.multiply(m, worn), "4a3a20", much)
    return ink(img, ImageChops.multiply(l, worn), "fffbe8", much)
def torn(img, rng, deep):
    """Cuts the rim unevenly."""
    w, h = img.size
    a = Image.new("L", (w, h), 0); pts = []
    def side(n, f):
        v = deep * 0.4
        for i in range(n):
            v = min(deep, max(0, v + rng.uniform(-2.2, 2.2))); pts.append(f(i / n, v))
    side(w // 8, lambda t, v: (t * w, v)); side(h // 8, lambda t, v: (w - 1 - v, t * h))
    side(w // 8, lambda t, v: (w - t * w, h - 1 - v)); side(h // 8, lambda t, v: (v, h - t * h))
    ImageDraw.Draw(a).polygon(pts, fill=255)
    img = img.convert("RGB"); img.putalpha(a); return img

def old_print(size, rng):
    img = Image.new("RGB", size, hexa("e6d6ac"))
    img = ink(img, cloud(size, 150), "c9ac70", 0.42)
    img = ink(img, cloud(size, 40), "f4e8c6", 0.35)
    img = ink(img, edges(size, 95, 60), "8a5f2a", 0.8)
    spots = Image.new("L", size, 0); d = ImageDraw.Draw(spots)
    for _ in range(90):
        x, y, r = rng.uniform(0, size[0]), rng.uniform(0, size[1]), rng.choice([2, 3, 3, 5, 9])
        d.ellipse((x - r, y - r, x + r, y + r), fill=rng.randint(60, 200))
    img = ink(img, spots.filter(ImageFilter.GaussianBlur(2.5)), "8d5a24", 0.5)
    img = grain(fibres(img, rng, 500, ["8f7440", "fff4d4"]), 60, 0.4)
    img = crease(img, size[0] // 2, True, 0.4); img = crease(img, int(size[1] * 0.5), False, 0.4)
    return torn(img, rng, 9)

for k, size in SIZES.items():
    old_print(size, random.Random(3)).save(os.path.join(OUT, k + ".webp"), quality=88, method=6)
