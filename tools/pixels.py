"""Common drawing primitives. All coordinates are native game pixels."""
from math import sin, cos, pi, sqrt, atan2, hypot, floor
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageColor

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'game' / 'art'
OUT.mkdir(exist_ok=True)
INK = '#111328'


def rgb(c):
    return ImageColor.getrgb(c) if isinstance(c, str) else c


def mix(a, b, t):
    t = max(0, min(1, t))
    return tuple(round(i + (j-i)*t) for i, j in zip(rgb(a), rgb(b)))


def ramp(colors, t):
    i = min(len(colors)-2, max(0, floor(t)))
    return mix(colors[i], colors[i+1], t-i)


def sheet(w, h, c=None):
    im = Image.new('RGBA', (w, h), c)
    return im, ImageDraw.Draw(im)


def stroke(d, points, color, thick=1):
    d.line(points, fill=color, width=thick, joint='curve')


def disk(d, x, y, rx, ry, c):
    d.ellipse((x-rx, y-ry, x+rx, y+ry), c)


def star(d, x, y, size, c):
    stroke(d, [(x-size, y), (x+size, y)], c)
    stroke(d, [(x, y-size), (x, y+size)], c)
    if size >= 3:
        d.rectangle((x-1,y-1,x+1,y+1), c)


def bevel(d, box, c, corner=2):
    x, y, u, v = box
    n = corner
    d.polygon([(x+n,y),(u-n,y),(u,y+n),(u,v-n),(u-n,v),(x+n,v),(x,v-n),(x,y+n)], c)


def put(im, name):
    im.save(OUT / (name+'.png'))


def strip(images):
    w, h = images[0].size
    out, _ = sheet(w*len(images), h)
    for i, image in enumerate(images):
        out.alpha_composite(image, (w*i, 0))
    return out


def noise(w, h, seed, scale=1):
    rng = Random(seed)
    src = Image.frombytes('L', (w//scale+2,h//scale+2), rng.randbytes((w//scale+2)*(h//scale+2)))
    return src.resize((w,h),Image.Resampling.BICUBIC).load()
