# Flat cartoon UI icons (128 px, drawn at 4x then downsampled for smooth edges). All original.
from PIL import Image, ImageDraw
import math
S = 512; O = (43, 33, 64, 255)
OUT = "/workspace/not-a-fake-game/project/assets/icons/"
def new(): return Image.new("RGBA", (S, S), (0, 0, 0, 0))
def save(im, n): im.resize((128, 128), Image.LANCZOS).save(OUT + n + ".png")
def circ(d, cx, cy, r, fill, w=22): d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=O, width=w)
def star_pts(cx, cy, ro, ri, n=5, rot=-90):
    return [(cx + (ro if k % 2 == 0 else ri) * math.cos(math.radians(rot + k * 180 / n)), cy + (ro if k % 2 == 0 else ri) * math.sin(math.radians(rot + k * 180 / n))) for k in range(2 * n)]
# star / star empty
for name, fill in (("star", (255, 210, 60, 255)), ("star_empty", (200, 200, 215, 255))):
    im = new(); d = ImageDraw.Draw(im)
    d.polygon(star_pts(256, 270, 230, 105), fill=fill, outline=O, width=24)
    if name == "star": d.polygon(star_pts(230, 230, 60, 28), fill=(255, 244, 190, 255))
    save(im, name)
# coin
im = new(); d = ImageDraw.Draw(im); circ(d, 256, 256, 220, (255, 201, 60, 255), 24); circ(d, 256, 256, 160, (255, 220, 110, 255), 0)
d.polygon(star_pts(256, 262, 100, 45), fill=(224, 154, 31, 255)); save(im, "coin")
# lock
im = new(); d = ImageDraw.Draw(im)
d.arc((150, 60, 362, 300), 180, 360, fill=O, width=60); d.arc((165, 75, 347, 285), 180, 360, fill=(200, 205, 225, 255), width=30)
d.rounded_rectangle((110, 210, 402, 460), 50, fill=(255, 201, 60, 255), outline=O, width=24); circ(d, 256, 320, 34, O, 0); d.rectangle((244, 320, 268, 400), fill=O)
save(im, "lock")
# gear
im = new(); d = ImageDraw.Draw(im)
pts = []
for k in range(16):
    a = math.radians(k * 22.5); r = 225 if (k % 2 == 0) else 175
    for da in (-7, 7): pts.append((256 + r * math.cos(a + math.radians(da)), 256 + r * math.sin(a + math.radians(da))))
d.polygon(pts, fill=(170, 190, 230, 255), outline=O, width=22); circ(d, 256, 256, 70, (255, 255, 255, 255)); save(im, "gear")
# pause
im = new(); d = ImageDraw.Draw(im)
for x in (150, 300): d.rounded_rectangle((x, 110, x + 70, 400), 24, fill=(255, 255, 255, 255), outline=O, width=22)
save(im, "pause")
# back arrow
im = new(); d = ImageDraw.Draw(im); d.polygon([(90, 256), (260, 90), (260, 190), (420, 190), (420, 322), (260, 322), (260, 422)], fill=(255, 255, 255, 255), outline=O, width=24); save(im, "back")
# squad (three heads)
im = new(); d = ImageDraw.Draw(im)
for (cx, cy, s) in ((150, 300, 0.8), (362, 300, 0.8), (256, 250, 1.0)):
    circ(d, cx, cy, 110 * s, (255, 217, 184, 255)); d.chord((cx - 125 * s, cy - 130 * s, cx + 125 * s, cy + 70 * s), 180, 360, fill=(74, 163, 255, 255), outline=O, width=20)
    circ(d, cx - 35 * s, cy + 25 * s, 13 * s, O, 0); circ(d, cx + 35 * s, cy + 25 * s, 13 * s, O, 0)
save(im, "squad")
# power (bullet)
im = new(); d = ImageDraw.Draw(im)
d.rounded_rectangle((176, 200, 336, 440), 20, fill=(255, 176, 46, 255), outline=O, width=22)
d.chord((176, 60, 336, 330), 180, 360, fill=(255, 220, 110, 255), outline=O, width=22); d.rectangle((166, 400, 346, 450), fill=(224, 154, 31, 255), outline=O, width=18)
save(im, "power")
# rate (lightning)
im = new(); d = ImageDraw.Draw(im); d.polygon([(300, 40), (120, 290), (240, 290), (190, 470), (390, 200), (270, 200)], fill=(255, 228, 92, 255), outline=O, width=24); save(im, "rate")
# armor (helmet)
im = new(); d = ImageDraw.Draw(im); d.chord((70, 100, 442, 470), 180, 360, fill=(95, 211, 106, 255), outline=O, width=24)
d.rounded_rectangle((50, 270, 462, 320), 25, fill=(58, 154, 76, 255), outline=O, width=20); d.polygon(star_pts(256, 200, 55, 24), fill=(255, 201, 60, 255)); save(im, "armor")
# range (target)
im = new(); d = ImageDraw.Draw(im)
for r, c in ((210, (255, 93, 122, 255)), (145, (255, 255, 255, 255)), (80, (255, 93, 122, 255))): circ(d, 256, 256, r, c)
d.line((256, 20, 256, 492), fill=O, width=20); d.line((20, 256, 492, 256), fill=O, width=20); save(im, "range")
# loot (coin stack)
im = new(); d = ImageDraw.Draw(im)
for k in range(4): d.ellipse((110, 330 - k * 70, 400, 450 - k * 70), fill=(255, 201, 60, 255), outline=O, width=20)
d.polygon(star_pts(255, 180, 45, 20), fill=(224, 154, 31, 255)); save(im, "loot")
# weapons
def blaster(col, tip):
    im = new(); d = ImageDraw.Draw(im)
    d.rounded_rectangle((70, 190, 400, 290), 40, fill=col, outline=O, width=22)
    d.rounded_rectangle((130, 260, 220, 420), 30, fill=col, outline=O, width=22)
    d.rounded_rectangle((380, 205, 450, 275), 20, fill=tip, outline=O, width=20)
    return im, d
im, d = blaster((111, 107, 136, 255), (255, 138, 43, 255)); save(im, "w_pea")
im, d = blaster((143, 233, 255, 255), (255, 255, 255, 255)); circ(d, 470, 150, 40, (220, 250, 255, 255), 14); circ(d, 420, 90, 25, (220, 250, 255, 255), 12); save(im, "w_bubble")
im, d = blaster((255, 210, 60, 255), (255, 255, 255, 255)); d.polygon(star_pts(450, 120, 60, 26), fill=(255, 240, 150, 255), outline=O, width=14); save(im, "w_star")
im, d = blaster((255, 122, 184, 255), (255, 228, 92, 255))
for (x, y, c) in ((440, 110, (74, 163, 255, 255)), (480, 170, (95, 211, 106, 255)), (400, 70, (255, 228, 92, 255))): d.rectangle((x - 18, y - 12, x + 18, y + 12), fill=c, outline=O, width=8)
save(im, "w_confetti")
im = new(); d = ImageDraw.Draw(im)
cols = [(255, 93, 122), (255, 176, 46), (255, 228, 92), (95, 211, 106), (74, 163, 255), (155, 107, 255)]
for k, c in enumerate(cols): d.rounded_rectangle((70, 175 + k * 20, 400, 205 + k * 20), 12, fill=c + (255,))
d.rounded_rectangle((70, 175, 400, 300), 40, outline=O, width=22); d.rounded_rectangle((130, 270, 220, 420), 30, fill=(240, 240, 255, 255), outline=O, width=22)
d.polygon(star_pts(450, 240, 60, 26, 4, 0), fill=(255, 255, 255, 255), outline=O, width=12); save(im, "w_rainbow")
# play triangle
im = new(); d = ImageDraw.Draw(im); d.polygon([(150, 90), (430, 256), (150, 422)], fill=(255, 255, 255, 255), outline=O, width=26); save(im, "play")
# trophy for map / crown
im = new(); d = ImageDraw.Draw(im); d.polygon([(70, 380), (70, 160), (170, 260), (256, 120), (342, 260), (442, 160), (442, 380)], fill=(255, 210, 60, 255), outline=O, width=24); save(im, "crown")
print("icons ok")
