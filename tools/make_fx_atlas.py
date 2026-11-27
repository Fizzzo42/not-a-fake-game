# Particle atlas (4x2 cells of 64 px): glow, sparkle, ring, streak, puff, confetti, coin, bubble. White = tinted in shader.
from PIL import Image, ImageDraw, ImageFilter
import math
C = 64; img = Image.new("RGBA", (C * 4, C * 2), (0, 0, 0, 0))
def cell(i):
    return Image.new("RGBA", (C, C), (0, 0, 0, 0))
def put(im, i): img.paste(im, ((i % 4) * C, (i // 4) * C))
# 0 soft glow
im = cell(0); px = im.load()
for y in range(C):
    for x in range(C):
        d = math.hypot(x - C / 2 + .5, y - C / 2 + .5) / (C / 2)
        a = max(0.0, 1 - d) ** 2.2
        px[x, y] = (255, 255, 255, int(255 * a))
put(im, 0)
# 1 sparkle (4-point star + glow)
im = cell(1); px = im.load()
for y in range(C):
    for x in range(C):
        dx = abs(x - C / 2 + .5) / (C / 2); dy = abs(y - C / 2 + .5) / (C / 2)
        s = max(0.0, 1 - (dx ** 0.5 + dy ** 0.5) / 1.0) ** 1.4
        g = max(0.0, 1 - math.hypot(dx, dy)) ** 3 * 0.6
        px[x, y] = (255, 255, 255, int(255 * min(1, s * 1.6 + g)))
put(im, 1)
# 2 ring
im = cell(2); px = im.load()
for y in range(C):
    for x in range(C):
        d = math.hypot(x - C / 2 + .5, y - C / 2 + .5) / (C / 2)
        a = max(0.0, 1 - abs(d - 0.8) / 0.14)
        px[x, y] = (255, 255, 255, int(255 * a ** 1.5))
put(im, 2)
# 3 streak (tracer): bright core along x
im = cell(3); px = im.load()
for y in range(C):
    for x in range(C):
        u = (x + .5) / C; v = abs(y - C / 2 + .5) / (C / 2)
        a = max(0.0, 1 - v) ** 2.5 * (u ** 0.6) * min(1, (1 - u) * 8)
        core = max(0.0, 1 - v * 3) * u
        c = int(255)
        px[x, y] = (c, c, c, int(255 * min(1, a + core)))
put(im, 3)
# 4 puff (cloud)
im = cell(4); d = ImageDraw.Draw(im)
for (cx, cy, r) in ((32, 36, 18), (20, 32, 12), (44, 30, 13), (30, 22, 12), (40, 42, 11)):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 255, 255, 235))
im = im.filter(ImageFilter.GaussianBlur(1.6)); put(im, 4)
# 5 confetti (rounded square)
im = cell(5); d = ImageDraw.Draw(im); d.rounded_rectangle((14, 20, 50, 44), 6, fill=(255, 255, 255, 255)); put(im, 5)
# 6 coin (coloured)
im = cell(6); d = ImageDraw.Draw(im)
d.ellipse((6, 6, 58, 58), fill=(224, 154, 31, 255)); d.ellipse((9, 7, 55, 53), fill=(255, 201, 60, 255))
pts = []
for k in range(10):
    a = -math.pi / 2 + k * math.pi / 5; r = 15 if k % 2 == 0 else 6.5
    pts.append((32 + r * math.cos(a), 30 + r * math.sin(a)))
d.polygon(pts, fill=(255, 236, 150, 255)); put(im, 6)
# 7 bubble
im = cell(7); px = im.load()
for y in range(C):
    for x in range(C):
        dd = math.hypot(x - C / 2 + .5, y - C / 2 + .5) / (C / 2 - 2)
        a = 0 if dd > 1 else 0.25 + 0.75 * dd ** 4
        hl = max(0.0, 1 - math.hypot(x - 22, y - 20) / 7)
        px[x, y] = (255, 255, 255, int(255 * min(1, a + hl)))
put(im, 7)
img.save("/workspace/not-a-fake-game/project/assets/tex/fx_atlas.png"); print("atlas ok")
