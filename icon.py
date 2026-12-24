"""Draws the Record Area icon (icon.png, 1024 px): the wide monitor, the two lime lines, a record dot. Run: python -I icon.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from pathlib import Path
S = 2; N = 1024 * S
LIME, RED = (182, 242, 60), (255, 77, 94)
def layer(): return Image.new("RGBA", (N, N), (0, 0, 0, 0))
def box(d, x0, y0, x1, y1, r, **k): d.rounded_rectangle([v * S for v in (x0, y0, x1, y1)], r * S, **k)
def glow(img, src, r, gain=1.0):
    g = src.filter(ImageFilter.GaussianBlur(r * S)); a = g.getchannel("A").point(lambda v: min(255, int(v * gain))); g.putalpha(a)
    return Image.alpha_composite(img, g)
# the tile: a superellipse on the macOS icon grid (824 px in 1024)
yy, xx = np.mgrid[0:N, 0:N]; c = (N - 1) / 2; h = 412 * S
d5 = (np.abs((xx - c) / h) ** 5 + np.abs((yy - c) / h) ** 5) ** 0.2
mask = Image.fromarray((np.clip((1 - d5) * h + .5, 0, 1) * 255).astype("uint8"))
t = np.clip((yy - 100 * S) / (824 * S), 0, 1)[..., None]
bg = (1 - t) * np.array([38, 43, 54]) + t * np.array([10, 11, 14])
img = Image.fromarray(np.dstack([bg, np.full((N, N), 255)]).astype("uint8"), "RGBA")
# the monitor, dim, with the recorded middle lit
m = layer(); d = ImageDraw.Draw(m)
box(d, 164, 352, 860, 640, 30, fill=(20, 23, 29, 255), outline=(92, 100, 114, 255), width=12 * S)
d.polygon([(v[0] * S, v[1] * S) for v in ((470, 640), (554, 640), (572, 716), (452, 716))], fill=(70, 77, 90, 255))
box(d, 392, 704, 632, 728, 12, fill=(92, 100, 114, 255))
img = Image.alpha_composite(img, m)
a = layer(); ImageDraw.Draw(a).rectangle([340 * S, 364 * S, 684 * S, 628 * S], fill=LIME + (34,)); img = Image.alpha_composite(img, a)
# the two lines, taller than the monitor
l = layer(); d = ImageDraw.Draw(l)
for x in (340, 684): box(d, x - 13, 262, x + 13, 730, 13, fill=LIME + (255,))
img = glow(img, l, 26, 1.3); img = Image.alpha_composite(img, l)
# the record dot
r = layer(); ImageDraw.Draw(r).ellipse([(512 - 74) * S, (496 - 74) * S, (512 + 74) * S, (496 + 74) * S], fill=RED + (255,))
img = glow(img, r, 30, 1.2); img = Image.alpha_composite(img, r)
# a thin light edge on the tile
inner = Image.fromarray((np.clip((1 - d5) * h - 3 * S + .5, 0, 1) * 255).astype("uint8"))
edge = Image.new("RGBA", (N, N), (255, 255, 255, 0)); edge.putalpha(ImageChops.subtract(mask, inner).point(lambda v: v * 38 // 255))
img = Image.alpha_composite(img, edge); img.putalpha(mask)
img.resize((1024, 1024), Image.LANCZOS).save(Path(__file__).with_name("icon.png"))
