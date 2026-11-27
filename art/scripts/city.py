# City hub assets: 7 tappable buildings + plaza ground + props. Buildings face Blender -Y (= Godot +Z, towards the hub camera).
# All parts palette-UV mapped (one texture, one shader). Wall colours use TINT cells so each building can be re-tinted per material.
exec(open('/workspace/not-a-fake-game/art/scripts/lib.py').read())
import math, random, json, bmesh
random.seed(11)

def prism(loc, w, d, h, col, ridge='y', rot=(0, 0, 0)):
    """gable roof block: base w (x) * d (y), height h. ridge along y -> triangle faces at front/back."""
    bm = bmesh.new()
    if ridge == 'y':
        pts = [(-w/2, -d/2, 0), (w/2, -d/2, 0), (0, -d/2, h), (-w/2, d/2, 0), (w/2, d/2, 0), (0, d/2, h)]
    else:
        pts = [(-w/2, -d/2, 0), (-w/2, d/2, 0), (-w/2, 0, h), (w/2, -d/2, 0), (w/2, d/2, 0), (w/2, 0, h)]
    v = [bm.verts.new(p) for p in pts]
    for f in ((0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)):
        bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=_mat(loc, rot, (1, 1, 1)), verts=bm.verts)
    return _finish(bm, col, False, 'prism')

def gable_roof(cx, cy, z, w, d, h, col, trim='white', ridge='y'):
    """roof with overhang slabs (thick, slightly rounded) + ridge cap + trim on the gable."""
    hw = w / 2 + 0.18
    if ridge == 'y':
        ang = math.degrees(math.atan2(h, w / 2))
        L = math.hypot(w / 2, h) + 0.25
        for s in (-1, 1):
            box((cx + s * (w / 4 + 0.03), cy, z + h / 2 + 0.06), (L, d + 0.45, 0.16), col, rot=(0, s * ang, 0), bevel=0.05, segs=2)
            # scalloped tile rows
            for k in range(4):
                t = (k + 0.5) / 4.0
                px = cx + s * (w / 2 + 0.1) * (1 - t); pz = z + h * t + 0.17
                cyl((px, cy, pz), 0.05, 0.05, d + 0.4, col, rot=(90, 0, 0), seg=8)
        prism((cx, cy, z), w, d - 0.02, h, 'tint_pale')
        cyl((cx, cy, z + h + 0.12), 0.09, 0.09, d + 0.5, trim, rot=(90, 0, 0), seg=10)
    else:
        ang = math.degrees(math.atan2(h, d / 2))
        L = math.hypot(d / 2, h) + 0.25
        for s in (-1, 1):
            box((cx, cy + s * (d / 4 + 0.03), z + h / 2 + 0.06), (w + 0.45, L, 0.16), col, rot=(s * ang, 0, 0), bevel=0.05, segs=2)
            for k in range(4):
                t = (k + 0.5) / 4.0
                py = cy + s * (d / 2 + 0.1) * (1 - t); pz = z + h * t + 0.17
                cyl((cx, py, pz), 0.05, 0.05, w + 0.4, col, rot=(0, 90, 0), seg=8)
        prism((cx, cy, z), w, d, h, 'tint_pale', ridge='x')
        cyl((cx, cy, z + h + 0.12), 0.09, 0.09, w + 0.5, trim, rot=(0, 90, 0), seg=10)

def window(x, y, z, w=0.55, h=0.7, frame='white', glass='cyan', shutters=None, arch=False, box_sill=True):
    """window on a wall whose outer face is at y (facing -Y)."""
    box((x, y - 0.03, z), (w + 0.14, 0.08, h + 0.14), frame, bevel=0.03, segs=1)
    box((x, y - 0.07, z), (w, 0.04, h), glass)
    if arch:
        cyl((x, y - 0.03, z + h / 2), (w + 0.14) / 2, (w + 0.14) / 2, 0.08, frame, rot=(90, 0, 0), seg=14)
        cyl((x, y - 0.07, z + h / 2), w / 2, w / 2, 0.04, glass, rot=(90, 0, 0), seg=14)
    box((x, y - 0.1, z), (0.04, 0.03, h), frame)
    box((x, y - 0.1, z + 0.04), (w, 0.03, 0.04), frame)
    box((x - w * 0.22, y - 0.095, z + h * 0.22), (w * 0.18, 0.02, h * 0.12), 'white')  # glint
    if box_sill:
        box((x, y - 0.12, z - h / 2 - 0.06), (w + 0.26, 0.2, 0.07), frame, bevel=0.025, segs=1)
    if shutters:
        for s in (-1, 1):
            box((x + s * (w / 2 + 0.2), y - 0.05, z), (0.2, 0.05, h + 0.06), shutters, bevel=0.02, segs=1)
            box((x + s * (w / 2 + 0.2), y - 0.08, z), (0.12, 0.02, 0.03), 'white')

def flowerbox(x, y, z, w=0.6):
    box((x, y - 0.16, z), (w, 0.18, 0.14), 'wood', bevel=0.03, segs=1)
    for i in range(5):
        c = random.choice(['pink', 'red', 'yellow', 'white'])
        sphere((x - w / 2 + 0.08 + i * (w - 0.16) / 4, y - 0.16, z + 0.12), 0.055, 'green', seg=6, rings=4)
        sphere((x - w / 2 + 0.08 + i * (w - 0.16) / 4, y - 0.2, z + 0.16), 0.04, c, seg=6, rings=4)

def door(x, y, z0, w=0.8, h=1.2, col='wood', frame='white'):
    box((x, y - 0.03, z0 + h / 2), (w + 0.18, 0.08, h), frame, bevel=0.03, segs=1)
    cyl((x, y - 0.03, z0 + h), (w + 0.18) / 2, (w + 0.18) / 2, 0.08, frame, rot=(90, 0, 0), seg=16)
    box((x, y - 0.07, z0 + h / 2), (w, 0.06, h), col)
    cyl((x, y - 0.07, z0 + h), w / 2, w / 2, 0.06, col, rot=(90, 0, 0), seg=16)
    for k in (-1, 1):
        box((x + k * w * 0.22, y - 0.11, z0 + h * 0.55), (w * 0.3, 0.02, h * 0.75), 'wood_dark', bevel=0.01, segs=1)
    sphere((x + w * 0.32, y - 0.13, z0 + h * 0.5), 0.045, 'gold', seg=8, rings=5)
    box((x, y - 0.25, z0 + 0.04), (w + 0.5, 0.5, 0.08), 'metal', bevel=0.03, segs=1)   # step

def walls(cx, cy, w, d, h, col='tint_white', base='metal_dark', trim='white'):
    box((cx, cy, h / 2), (w, d, h), col, bevel=0.08, segs=2)
    box((cx, cy, 0.18), (w + 0.12, d + 0.12, 0.36), base, bevel=0.05, segs=1)          # stone plinth
    box((cx, cy, h - 0.05), (w + 0.16, d + 0.16, 0.16), trim, bevel=0.05, segs=1)      # cornice
    for sx in (-1, 1):                                                                 # corner pilasters
        box((cx + sx * (w / 2), cy - d / 2, h / 2), (0.2, 0.2, h - 0.2), trim, bevel=0.05, segs=1)

def flag(x, y, z, col='red', h=1.0, rot=0):
    cyl((x, y, z + h / 2), 0.03, 0.03, h, 'metal', seg=6)
    sphere((x, y, z + h + 0.02), 0.05, 'gold', seg=8, rings=5)
    # wavy pennant
    bm = bmesh.new()
    n = 6
    for side in (0, 1):
        top = []; bot = []
        for i in range(n + 1):
            t = i / n
            yy = math.sin(t * 3.0) * 0.06 + (0.004 if side else -0.004)
            top.append(bm.verts.new((t * 0.55, yy, h - 0.02)))
            bot.append(bm.verts.new((t * 0.55, yy, h - 0.36 + t * 0.17)))
        for i in range(n):
            if side: bm.faces.new((bot[i], bot[i + 1], top[i + 1], top[i]))
            else: bm.faces.new((top[i], top[i + 1], bot[i + 1], bot[i]))
    bmesh.ops.transform(bm, matrix=_mat((x, y, z), (0, 0, rot), (1, 1, 1)), verts=bm.verts)
    _finish(bm, col, False, 'flag')

def gear(loc, r, depth, col, rot=(90, 0, 0), teeth=8):
    cyl(loc, r, r, depth, col, rot=rot, seg=24)
    m = _mat(loc, rot, (1, 1, 1))
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        p = m @ Vector((math.cos(a) * r * 1.12, math.sin(a) * r * 1.12, 0))
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector((r * 0.38, r * 0.34, depth)), verts=bm.verts)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r * 0.06, segments=1, affect='EDGES')
        bmesh.ops.transform(bm, matrix=Matrix.Translation(p) @ m.to_3x3().to_4x4() @ Matrix.Rotation(a, 4, 'Z'), verts=bm.verts)
        _finish(bm, col, True, 'tooth')
    cyl(loc, r * 0.38, r * 0.38, depth * 1.3, 'white', rot=rot, seg=16)

def bush(x, y, s=1.0):
    for (dx, dy, r) in ((0, 0, 0.32), (0.26, 0.05, 0.24), (-0.26, 0.04, 0.26)):
        sphere((x + dx * s, y + dy * s, r * 0.8 * s), r * s, 'green' if r > 0.3 else 'green_dark', scl=(1, 1, 0.85), seg=10, rings=7)
    for k in range(3):
        a = random.uniform(0, 6.28)
        sphere((x + 0.3 * s * math.cos(a), y + 0.25 * s * math.sin(a), 0.36 * s), 0.05 * s, random.choice(['pink', 'yellow', 'white']), seg=6, rings=4)

def lamp(x, y):
    cyl((x, y, 0.08), 0.12, 0.14, 0.16, 'navy', seg=10)
    cyl((x, y, 0.9), 0.04, 0.05, 1.6, 'navy', seg=8)
    sphere((x, y, 1.78), 0.16, 'boss_eye', seg=12, rings=8)
    cyl((x, y, 1.94), 0.02, 0.2, 0.12, 'navy', seg=10)
    sphere((x, y, 2.02), 0.04, 'gold', seg=6, rings=4)

LAYOUT = {}

# =================================================================== BATTLE HQ (arena / colosseum) - the hero
reset()
R = 2.6
lathe([(R + 0.2, 0), (R + 0.2, 0.4), (R, 0.45), (R, 2.2), (R + 0.12, 2.25), (R + 0.12, 2.45), (R - 0.4, 2.45), (R - 0.4, 0)], 'tint_white', seg=40, smooth=True)
lathe([(R + 0.24, 0), (R + 0.24, 0.42), (0, 0.42)], 'metal_dark', seg=40)
# arches around the drum (front half shows), two tiers
for tier, (z, hh) in enumerate(((0.95, 0.75), (1.75, 0.5))):
    for i in range(16):
        a = math.pi * 2 * i / 16 + (0.2 if tier else 0)
        if -0.35 < math.sin(a) < 0.35 and math.cos(a) > 0 and False: pass
        x, y = math.cos(a) * (R + 0.02), math.sin(a) * (R + 0.02)
        rot = (90, 0, math.degrees(a) + 90)
        box((x, y, z), (0.42 if tier == 0 else 0.3, 0.06, hh), 'navy', rot=(0, 0, math.degrees(a) + 90))
        cyl((x, y, z + hh / 2), 0.21 if tier == 0 else 0.15, 0.21 if tier == 0 else 0.15, 0.06, 'navy', rot=rot, seg=12)
# crenellations on top
for i in range(24):
    a = math.pi * 2 * i / 24
    box((math.cos(a) * (R - 0.1), math.sin(a) * (R - 0.1), 2.6), (0.34, 0.3, 0.3), 'tint_white', rot=(0, 0, math.degrees(a)), bevel=0.06, segs=1)
# coloured band
torus((0, 0, 0.47), R + 0.03, 0.06, 'gold', seg=40, rseg=6)
torus((0, 0, 2.3), R + 0.14, 0.07, 'red', seg=40, rseg=6)
# grand gate at the front (-Y)
gy = -R - 0.15
box((0, gy + 0.1, 1.05), (1.9, 0.5, 2.1), 'tint_white', bevel=0.08, segs=2)
cyl((0, gy + 0.1, 2.1), 0.95, 0.95, 0.5, 'tint_white', rot=(90, 0, 0), seg=24)
box((0, gy - 0.16, 0.85), (1.2, 0.06, 1.7), 'red')
cyl((0, gy - 0.16, 1.7), 0.6, 0.6, 0.06, 'red', rot=(90, 0, 0), seg=20)
for k in range(5):
    box((-0.48 + k * 0.24, gy - 0.2, 0.95), (0.05, 0.03, 1.9), 'gold_dark')
box((0, gy - 0.2, 1.2), (1.2, 0.03, 0.05), 'gold_dark')
torus((0, gy - 0.15, 1.7), 0.66, 0.07, 'gold', rot=(90, 0, 0), seg=24, rseg=6, scl=(1, 1, 1))
for s in (-1, 1):   # gate towers
    cyl((s * 1.3, gy + 0.05, 1.5), 0.42, 0.45, 3.0, 'tint_white', seg=18)
    torus((s * 1.3, gy + 0.05, 2.95), 0.44, 0.06, 'gold', seg=18, rseg=6)
    cyl((s * 1.3, gy + 0.05, 3.45), 0.55, 0.0, 0.95, 'red', seg=18)
    sphere((s * 1.3, gy + 0.05, 3.95), 0.08, 'gold', seg=8, rings=5)
    window(s * 1.3, gy - 0.38, 2.2, 0.26, 0.4, frame='gold', glass='navy', arch=True, box_sill=False)
    flag(s * 1.3, gy + 0.05, 3.95, 'red' if s < 0 else 'blue', h=0.75, rot=0)
    lamp(s * 1.9, gy - 0.6)
# big emblem: star in a shield above the gate
cyl((0, gy - 0.2, 2.95), 0.55, 0.55, 0.14, 'blue', rot=(90, 0, 0), seg=28)
torus((0, gy - 0.27, 2.95), 0.55, 0.07, 'gold', rot=(90, 0, 0), seg=28, rseg=6)
star((0, gy - 0.32, 2.95), 0.38, 0.17, 0.1, 'gold', rot=(90, 0, 0))
# central banner pole + big trophy star floating on top
cyl((0, 0, 3.2), 0.07, 0.07, 1.6, 'metal', seg=8)
star((0, 0, 4.25), 0.55, 0.25, 0.22, 'gold', rot=(90, 0, 0))
# sandy arena floor visible from above
disc((0, 0, 0.44), R - 0.4, 'cream', seg=40)
disc((0, 0, 0.45), 0.7, 'gold', seg=24)
for i in range(6):   # banners on the wall
    a = math.pi * (1.15 + 0.14 * i)
    x, y = math.cos(a) * (R + 0.07), math.sin(a) * (R + 0.07)
    box((x, y, 1.75), (0.32, 0.04, 0.7), ['red', 'blue', 'gold'][i % 3], rot=(0, 0, math.degrees(a) + 90))
export('city_hq')

# =================================================================== MAP TOWER (world tower with a globe)
reset()
lathe([(1.15, 0), (1.15, 0.4), (1.0, 0.45), (0.9, 3.6), (1.05, 3.65), (1.05, 3.85), (0, 3.85)], 'tint_white', seg=28)
lathe([(1.2, 0), (1.2, 0.42), (0, 0.42)], 'metal_dark', seg=28)
torus((0, 0, 3.7), 1.0, 0.06, 'gold', seg=28, rseg=6)
# spiral windows
for i in range(5):
    a = -math.pi / 2 + (i - 2) * 0.55
    z = 1.0 + i * 0.5
    r = 1.0 - (z / 3.6) * 0.1
    x, y = math.cos(a) * r, math.sin(a) * r
    box((x, y, z), (0.32, 0.12, 0.45), 'white', rot=(0, 0, math.degrees(a) + 90), bevel=0.04, segs=1)
    box((x * 1.03, y * 1.03, z), (0.22, 0.08, 0.34), 'cyan', rot=(0, 0, math.degrees(a) + 90))
door(0, -1.07, 0.42, 0.7, 0.9, col='blue')
# balcony + globe
cyl((0, 0, 3.95), 1.25, 1.25, 0.18, 'white', seg=28)
for i in range(16):
    a = 2 * math.pi * i / 16
    cyl((math.cos(a) * 1.15, math.sin(a) * 1.15, 4.2), 0.03, 0.03, 0.35, 'navy', seg=6)
torus((0, 0, 4.38), 1.15, 0.04, 'navy', seg=28, rseg=5)
cyl((0, 0, 4.25), 0.15, 0.2, 0.5, 'gold', seg=12)
sphere((0, 0, 5.2), 0.75, 'cyan', seg=24, rings=16)
random.seed(3)
for k in range(9):   # continents
    th = random.uniform(0, 6.28); ph = random.uniform(-0.9, 0.9)
    p = Vector((math.cos(th) * math.cos(ph), math.sin(th) * math.cos(ph), math.sin(ph))) * 0.7
    sphere((p.x, p.y, 5.2 + p.z), random.uniform(0.16, 0.3), 'lime', scl=(1, 1, 0.6), rot=(0, math.degrees(math.pi / 2 - ph), math.degrees(th)), seg=10, rings=6)
torus((0, 0, 5.2), 0.88, 0.04, 'gold', rot=(70, 0, 20), seg=32, rseg=6)
sphere((0, 0, 6.05), 0.07, 'gold', seg=8, rings=5)
# little red pin
cyl((0.35, -0.55, 5.75), 0.015, 0.015, 0.3, 'white', seg=6, rot=(20, 10, 0))
sphere((0.38, -0.6, 5.92), 0.07, 'red', seg=8, rings=5)
flag(0.9, 0.3, 4.05, 'gold', h=0.8)
bush(-1.3, -0.6, 0.9); bush(1.3, -0.5, 0.8)
export('city_tower')

# =================================================================== ARMORY (stone keep, red roof, giant toy blaster sign)
reset()
walls(0, 0, 3.2, 2.4, 2.2, col='tint_white')
for i in range(5):  # stone blocks pattern
    for j in range(3):
        if random.random() < 0.45:
            box((-1.3 + i * 0.65 + (0.3 if j % 2 else 0), -1.22, 0.6 + j * 0.55), (0.42, 0.04, 0.26), 'tint_pale', bevel=0.03, segs=1)
gable_roof(0, 0, 2.2, 3.4, 2.6, 1.2, 'red', trim='gold', ridge='x')
door(0, -1.2, 0.36, 1.0, 1.15, col='wood_dark', frame='metal')
for s in (-1, 1):
    window(s * 1.05, -1.2, 1.45, 0.5, 0.55, frame='metal', glass='navy', shutters='red')
# giant toy blaster sign on the roof front
gy = -1.55
box((0, gy, 3.05), (1.5, 0.18, 0.5), 'gun_dark', bevel=0.08, segs=2)
box((-0.35, gy, 2.7), (0.32, 0.16, 0.5), 'gun_light', rot=(0, -15, 0), bevel=0.06, segs=1)
cyl((0.95, gy, 3.1), 0.14, 0.14, 0.5, 'gun_light', rot=(0, 90, 0), seg=12)
cyl((1.25, gy, 3.1), 0.19, 0.19, 0.1, 'orange', rot=(0, 90, 0), seg=12)
sphere((0.2, gy - 0.1, 3.15), 0.12, 'cyan', seg=10, rings=6)
box((-0.2, gy - 0.1, 3.05), (0.5, 0.04, 0.1), 'gold')
# shield emblems
for s in (-1, 1):
    sphere((s * 1.62, -1.25, 1.6), 0.32, 'blue' if s < 0 else 'red', scl=(0.25, 1, 1.15), rot=(0, 0, 90), seg=14, rings=8)
    star((s * 1.62, -1.35, 1.6), 0.15, 0.07, 0.06, 'gold', rot=(90, 0, 0))
# barrels & crates outside
for (x, y) in ((-1.9, -0.9), (-2.1, -0.3)):
    lathe([(0.0, 0), (0.25, 0), (0.3, 0.3), (0.25, 0.6), (0.0, 0.6)], 'wood', loc=(x, y, 0), seg=12)
    torus((x, y, 0.15), 0.27, 0.025, 'metal_dark', seg=12, rseg=4); torus((x, y, 0.45), 0.27, 0.025, 'metal_dark', seg=12, rseg=4)
box((1.9, -0.8, 0.25), (0.5, 0.5, 0.5), 'wood', bevel=0.04, segs=1, rot=(0, 0, 12))
box((1.9, -0.8, 0.25), (0.52, 0.06, 0.52), 'wood_dark', rot=(0, 0, 12))
box((1.95, -0.75, 0.68), (0.36, 0.36, 0.36), 'wood', bevel=0.03, segs=1, rot=(0, 0, -8))
cyl((0, 0.6, 3.2), 0.18, 0.2, 0.9, 'metal_dark', seg=10)   # chimney
export('city_armory')

# =================================================================== TRAINING GYM (blue roof, dumbbell on top, punching bag)
reset()
walls(0, 0, 3.4, 2.4, 2.0, col='tint_white')
gable_roof(0, 0, 2.0, 3.6, 2.6, 0.9, 'blue', trim='white', ridge='x')
door(-0.8, -1.2, 0.36, 0.9, 1.05, col='blue')
window(0.75, -1.2, 1.1, 1.2, 0.8, frame='white', glass='cyan')
box((0.75, -1.38, 1.62), (1.5, 0.3, 0.06), 'yellow', rot=(-20, 0, 0))   # awning
for k in range(6):
    box((0.15 + k * 0.24, -1.4, 1.6), (0.12, 0.31, 0.065), 'white', rot=(-20, 0, 0))
# dumbbell sign
gy = -1.4
cyl((0, gy, 3.25), 0.07, 0.07, 1.3, 'metal', rot=(0, 90, 0), seg=10)
for s in (-1, 1):
    cyl((s * 0.55, gy, 3.25), 0.3, 0.3, 0.2, 'gun_dark', rot=(0, 90, 0), seg=16)
    cyl((s * 0.72, gy, 3.25), 0.24, 0.24, 0.14, 'red', rot=(0, 90, 0), seg=16)
cyl((0, -0.6, 2.75), 0.04, 0.04, 0.5, 'metal', seg=6)
# punching bag stand
cyl((2.1, -0.6, 0.9), 0.04, 0.04, 1.8, 'metal_dark', seg=6)
box((1.85, -0.6, 1.8), (0.6, 0.06, 0.06), 'metal_dark')
lathe([(0.0, 0), (0.17, 0.02), (0.2, 0.3), (0.2, 0.75), (0.15, 0.85), (0.0, 0.88)], 'red', loc=(1.6, -0.6, 0.65), seg=12)
torus((1.6, -0.6, 1.25), 0.2, 0.025, 'gold', seg=12, rseg=4)
# little running track painted next to it
box((0, -1.9, 0.02), (3.6, 0.5, 0.03), 'orange')
for k in range(7):
    box((-1.5 + k * 0.5, -1.9, 0.04), (0.22, 0.04, 0.02), 'white')
export('city_gym')

# =================================================================== WARDROBE / BARBER (pink shop, striped awning, giant hat, barber pole)
reset()
walls(0, 0, 2.6, 2.2, 2.6, col='tint_white')
gable_roof(0, 0, 2.6, 2.8, 2.4, 1.1, 'purple', trim='white', ridge='y')
window(0, -1.1, 1.0, 1.6, 0.85, frame='white', glass='cyan', box_sill=False)
# mannequin silhouette in the window
sphere((-0.4, -1.12, 0.95), 0.16, 'pink', scl=(1, 0.3, 1.2), seg=10, rings=6)
sphere((-0.4, -1.12, 1.22), 0.09, 'cream', scl=(1, 0.3, 1), seg=8, rings=5)
sphere((0.4, -1.12, 1.25), 0.14, 'gold', scl=(1.3, 0.3, 0.6), seg=10, rings=6)   # hat on display
door(0, -1.1, 1.65, 0.0, 0.0) if False else None
window(-0.65, -1.1, 2.05, 0.42, 0.42, frame='white', glass='cyan', shutters='pink', arch=True)
window(0.65, -1.1, 2.05, 0.42, 0.42, frame='white', glass='cyan', shutters='pink', arch=True)
# scalloped awning
for k in range(7):
    c = 'stripe_a' if k % 2 == 0 else 'stripe_b'
    x = -1.05 + k * 0.35
    box((x, -1.42, 1.62), (0.35, 0.65, 0.05), c, rot=(-28, 0, 0))
    sphere((x, -1.72, 1.45), 0.17, c, scl=(1, 0.3, 0.5), seg=10, rings=6, cut_above=0.0)
# barber pole
cyl((1.45, -1.15, 1.0), 0.13, 0.13, 1.2, 'white', seg=14)
for k in range(5):
    torus((1.45, -1.15, 0.5 + k * 0.24), 0.135, 0.03, 'red' if k % 2 == 0 else 'blue', rot=(18, 0, 0), seg=14, rseg=4)
sphere((1.45, -1.15, 1.65), 0.15, 'gold', seg=10, rings=6)
sphere((1.45, -1.15, 0.36), 0.15, 'gold', scl=(1, 1, 0.5), seg=10, rings=6)
# giant top hat on the roof
cyl((0, -0.2, 3.85), 0.7, 0.7, 0.08, 'black', seg=24)
cyl((0, -0.2, 4.3), 0.45, 0.5, 0.85, 'black', seg=24)
cyl((0, -0.2, 4.0), 0.505, 0.505, 0.18, 'pink', seg=24)
sphere((0.38, -0.55, 4.05), 0.12, 'yellow', seg=8, rings=5)
# flowerboxes
flowerbox(-0.65, -1.1, 1.72, 0.55); flowerbox(0.65, -1.1, 1.72, 0.55)
door(-1.0, -1.1, 0.36, 0.0001, 0.0001) if False else None
export('city_wardrobe')

# =================================================================== TREASURE VAULT (bank with columns, pediment, chest on top)
reset()
box((0, 0, 1.25), (3.2, 2.4, 2.5), 'tint_white', bevel=0.06, segs=1)
for k in range(3):   # steps
    box((0, -1.4 - k * 0.18, 0.3 - k * 0.1), (3.6 + k * 0.3, 0.5, 0.2), 'metal', bevel=0.03, segs=1)
for i in range(4):
    x = -1.2 + i * 0.8
    cyl((x, -1.35, 1.35), 0.17, 0.17, 2.0, 'white', seg=16)
    for k in range(6):
        a = 2 * math.pi * k / 6
        cyl((x + math.cos(a) * 0.15, -1.35 + math.sin(a) * 0.15, 1.35), 0.035, 0.035, 1.9, 'cream', seg=6)
    box((x, -1.35, 0.42), (0.46, 0.46, 0.14), 'cream', bevel=0.03, segs=1)
    box((x, -1.35, 2.3), (0.46, 0.46, 0.14), 'cream', bevel=0.03, segs=1)
box((0, -0.2, 2.5), (3.5, 2.9, 0.24), 'gold', bevel=0.05, segs=1)
prism((0, -1.05, 2.62), 3.4, 0.5, 0.75, 'cream', ridge='y')
box((0, -1.32, 2.62), (3.5, 0.08, 0.1), 'gold')
sphere((0, -1.32, 2.9), 0.2, 'gold', scl=(1, 0.3, 1), seg=12, rings=6)
cyl((0, -1.36, 2.9), 0.1, 0.1, 0.05, 'gold_dark', rot=(90, 0, 0), seg=12)
# round vault door
cyl((0, -1.22, 1.1), 0.62, 0.62, 0.1, 'metal', rot=(90, 0, 0), seg=28)
cyl((0, -1.28, 1.1), 0.5, 0.5, 0.06, 'metal_dark', rot=(90, 0, 0), seg=28)
for k in range(6):
    a = 2 * math.pi * k / 6
    box((math.cos(a) * 0.2, -1.33, 1.1 + math.sin(a) * 0.2), (0.38, 0.05, 0.06), 'gold', rot=(0, -math.degrees(a), 0))
cyl((0, -1.34, 1.1), 0.1, 0.1, 0.06, 'gold', rot=(90, 0, 0), seg=12)
# chest on the roof
cx, cy, cz = 0, 0.2, 2.62
box((cx, cy, cz + 0.35), (1.3, 0.85, 0.7), 'wood', bevel=0.06, segs=2)
cyl((cx, cy, cz + 0.7), 0.43, 0.43, 1.3, 'wood', rot=(0, 90, 0), seg=16, scl=(1, 1, 1))
for s in (-1, 0, 1):
    box((cx + s * 0.5, cy, cz + 0.35), (0.12, 0.9, 0.72), 'gold', bevel=0.02, segs=1)
    torus((cx + s * 0.5, cy, cz + 0.7), 0.44, 0.05, 'gold', rot=(0, 90, 0), seg=16, rseg=4)
box((cx, cy - 0.45, cz + 0.62), (0.26, 0.08, 0.3), 'gold_dark', bevel=0.03, segs=1)
for k in range(9):   # coins spilling
    sphere((cx + random.uniform(-0.6, 0.6), cy - 0.25 + random.uniform(-0.2, 0.2), cz + 1.05 + random.uniform(0, 0.1)), 0.12, 'gold', scl=(1, 1, 0.3), seg=10, rings=5)
for k in range(6):
    cyl((random.uniform(-1.4, 1.4), -1.95 + random.uniform(-0.1, 0.1), 0.05), 0.11, 0.11, 0.05, 'gold', seg=10)
for s in (-1, 1):
    lamp(s * 1.9, -2.0)
export('city_vault')

# =================================================================== SETTINGS COTTAGE (small house with a big cog)
reset()
walls(0, 0, 2.0, 1.8, 1.6, col='tint_white')
gable_roof(0, 0, 1.6, 2.2, 2.0, 1.0, 'green', trim='white', ridge='y')
door(-0.4, -0.9, 0.36, 0.6, 0.85, col='green')
window(0.5, -0.9, 1.0, 0.45, 0.5, shutters='green')
flowerbox(0.5, -0.9, 0.62, 0.55)
window(0, -0.95, 2.05, 0.3, 0.3, arch=True, box_sill=False)
gear((0.75, 0.2, 2.9), 0.55, 0.18, 'metal', rot=(90, 0, 0), teeth=8)
gear((1.3, 0.25, 2.45), 0.3, 0.14, 'gold', rot=(90, 0, 25), teeth=7)
cyl((-0.6, 0.4, 2.6), 0.14, 0.16, 0.7, 'brown_dark', seg=10)  # chimney
# little fence
for k in range(7):
    box((-1.5 + k * 0.5, -1.55, 0.25), (0.1, 0.06, 0.5), 'white', bevel=0.02, segs=1)
box((-0.0, -1.57, 0.32), (3.1, 0.05, 0.07), 'white')
bush(1.35, -0.7, 0.7)
export('city_settings')

# =================================================================== props
reset()   # fountain (plaza centre)
lathe([(0, 0), (1.5, 0), (1.55, 0.35), (1.35, 0.4), (1.3, 0.2), (0, 0.2)], 'white', seg=32)
disc((0, 0, 0.3), 1.32, 'cyan', seg=32)
cyl((0, 0, 0.7), 0.16, 0.22, 0.8, 'white', seg=14)
lathe([(0, 0), (0.7, 0), (0.75, 0.15), (0.6, 0.18), (0, 0.1)], 'white', loc=(0, 0, 1.05), seg=24)
disc((0, 0, 1.2), 0.6, 'cyan', seg=24)
sphere((0, 0, 1.55), 0.22, 'cyan', scl=(1, 1, 1.6), seg=12, rings=8)
sphere((0, 0, 1.9), 0.12, 'white', seg=10, rings=6)
torus((0, 0, 0.36), 1.45, 0.06, 'gold', seg=32, rseg=5)
export('city_fountain')

reset()   # cloud
for (x, y, z, r) in ((0, 0, 0, 0.9), (0.9, 0.1, -0.15, 0.7), (-0.9, 0, -0.2, 0.65), (0.4, 0.3, 0.35, 0.6), (-0.35, -0.2, 0.3, 0.55)):
    sphere((x, y, z), r, 'white', scl=(1, 0.8, 0.75), seg=14, rings=8)
export('city_cloud')

reset()   # citizen: round bean with a beret, stubby feet (tinted body)
sphere((0, 0, 0.17), 0.12, 'tint_mid', scl=(1, 0.95, 1.2), seg=12, rings=8)
sphere((0, 0, 0.36), 0.12, 'skin', seg=12, rings=8)
for s in (-1, 1):
    sphere((s * 0.045, 0.105, 0.37), 0.02, 'eye', scl=(0.8, 0.5, 1.1), seg=6, rings=4)
    sphere((s * 0.07, 0.095, 0.335), 0.018, 'blush', scl=(1.2, 0.4, 0.7), seg=6, rings=3)
    sphere((s * 0.05, 0.0, 0.035), 0.04, 'gun_dark', scl=(1, 1.3, 0.7), seg=6, rings=4)
    sphere((s * 0.12, 0.02, 0.18), 0.03, 'skin', seg=6, rings=4)
sphere((0, 0, 0.46), 0.11, 'tint_dark', scl=(1.15, 1.15, 0.45), seg=12, rings=6)
sphere((0, 0, 0.51), 0.025, 'tint_dark', seg=6, rings=4)
disc((0, 0, 0.004), 0.12, 'shadow')
export('city_citizen')

reset()   # bench
for s in (-1, 1):
    box((s * 0.5, 0, 0.18), (0.08, 0.35, 0.36), 'navy', bevel=0.02, segs=1)
for k in range(3):
    box((0, -0.1 + k * 0.1, 0.38), (1.2, 0.08, 0.04), 'wood', bevel=0.015, segs=1)
box((0, 0.17, 0.6), (1.2, 0.04, 0.2), 'wood', bevel=0.015, segs=1)
export('city_bench')

reset(); lamp(0, 0); export('city_lamp')

# =================================================================== ground: grass, round plaza with paving rings, paths to each building
LAYOUT = {   # Blender XY (Godot: x, z = -y), building yaw (deg around Godot Y), label, action, label height
 "hq": [0.0, 8.5, 0, "BATTLE", "play", 5.0],
 "tower": [-7.5, 8.0, 15, "WORLD MAP", "map", 6.8],
 "vault": [7.5, 8.0, -15, "TREASURE", "vault", 4.4],
 "armory": [-9.0, 1.0, 35, "ARMORY", "armory", 4.6],
 "gym": [9.0, 1.0, -35, "TRAINING", "gym", 4.4],
 "wardrobe": [-7.5, -6.0, 50, "WARDROBE", "wardrobe", 5.2],
 "settings": [7.5, -6.0, -50, "SETTINGS", "settings", 3.6],
}
reset()
box((0, 0, -0.06), (70, 70, 0.1), 'green')
# plaza
cyl((0, 0, 0.0), 5.2, 5.2, 0.06, 'metal', seg=48)
cyl((0, 0, 0.02), 4.6, 4.6, 0.06, 'cream', seg=48)
for ring, rr in enumerate((1.9, 2.9, 3.9)):
    torus((0, 0, 0.05), rr, 0.05, 'wood' if ring % 2 else 'gold', scl=(1, 1, 0.3), seg=48, rseg=4)
for k in range(12):
    a = 2 * math.pi * k / 12
    box((math.cos(a) * 3.4, math.sin(a) * 3.4, 0.06), (0.8, 0.12, 0.02), 'wood', rot=(0, 0, math.degrees(a)))
for key, (x, y, yaw, *_r) in LAYOUT.items():
    d = math.hypot(x, y); a = math.atan2(y, x)
    L = d - 4.0
    mx, my = math.cos(a) * (4.0 + L / 2 - 1.0), math.sin(a) * (4.0 + L / 2 - 1.0)
    box((mx, my, 0.0), (L, 1.6, 0.06), 'metal', rot=(0, 0, math.degrees(a)))
    box((mx, my, 0.02), (L, 1.3, 0.06), 'cream', rot=(0, 0, math.degrees(a)))
    for t in range(int(L / 0.9)):
        px = math.cos(a) * (3.5 + t * 0.9); py = math.sin(a) * (3.5 + t * 0.9)
        box((px, py, 0.055), (0.5, 0.9, 0.02), 'wood', rot=(0, 0, math.degrees(a)), bevel=0.0)
    # building pad
    cyl((x, y, 0.0), 3.3 if key == 'hq' else 2.6, 3.3 if key == 'hq' else 2.6, 0.05, 'green_dark', seg=32)
# front road towards the camera
box((0, -12, 0.0), (1.6, 14, 0.06), 'metal'); box((0, -12, 0.02), (1.3, 14, 0.06), 'cream')
export('city_ground')

# scatter data for trees / bushes / flowers / lamps / benches (positions in Blender XY, written for Godot)
random.seed(21)
trees = []
for k in range(70):
    for _ in range(40):
        x, y = random.uniform(-22, 22), random.uniform(-16, 20)
        ok = math.hypot(x, y) > 6.0 and all(math.hypot(x - b[0], y - b[1]) > (4.3 if n == 'hq' else 3.4) for n, b in LAYOUT.items())
        ok = ok and abs(x) > 1.6 or y > 0 and ok
        # keep paths clear
        for n, b in LAYOUT.items():
            a = math.atan2(b[1], b[0]); dd = math.hypot(b[0], b[1])
            px = x * math.cos(a) + y * math.sin(a); py = -x * math.sin(a) + y * math.cos(a)
            if 0 < px < dd and abs(py) < 1.5: ok = False
        if ok:
            trees.append([round(x, 2), round(y, 2), round(random.uniform(0.85, 1.35), 2), random.random() < 0.35]); break
lamps = [[round(math.cos(a) * 5.0, 2), round(math.sin(a) * 5.0, 2)] for a in [math.radians(d) for d in (22, 68, 112, 158, 202, 248, 292, 338)]]
benches = [[round(math.cos(a) * 4.2, 2), round(math.sin(a) * 4.2, 2), round(math.degrees(a) + 90, 1)] for a in [math.radians(d) for d in (45, 135, 225, 315)]]
json.dump({"buildings": LAYOUT, "trees": trees, "lamps": lamps, "benches": benches},
          open('/workspace/not-a-fake-game/project/game/core/city_layout.json', 'w'))
print("LAYOUT written", len(trees), "trees")
