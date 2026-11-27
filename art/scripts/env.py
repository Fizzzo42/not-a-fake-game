# Environment + gameplay props. Colors named env_* change with the world palette (meadow / candy / snow).
exec(open('/workspace/not-a-fake-game/art/scripts/lib.py').read())
import math, random
random.seed(7)

# --- track segment: 8 m wide road (x -4..4), 20 m long along +Y (= Godot -Z), checker tiles + curbs + shoulders
reset()
for i in range(4):
    for j in range(10):
        box((-3 + 2 * i, 1 + 2 * j, -0.01), (2.0, 2.0, 0.02), 'env_road' if (i + j) % 2 == 0 else 'env_road2')
for s in (-1, 1):
    for j in range(20):
        box((s * 4.22, 0.5 + j, 0.05), (0.44, 1.0, 0.14), 'env_curb_a' if j % 2 == 0 else 'env_curb_b', bevel=0.04, segs=1)
    box((s * 9.2, 10, -0.03), (9.5, 20, 0.02), 'env_ground')
export('track')

# --- big ground tile
reset(); box((0, 0, -0.06), (60, 60, 0.02), 'env_ground'); export('ground')

def rock(loc, r, sc=(1, 1, 0.7)):
    sphere(loc, r, random.choice(['env_rock', 'env_rock2']), scl=sc, rot=(random.uniform(-10, 10), random.uniform(-10, 10), random.uniform(0, 90)), seg=7, rings=5, smooth=False)

# ---------------- meadow props
reset()
disc((0, 0, 0.005), 0.9, 'env_ground2', seg=14)
cyl((0, 0, 0.5), 0.13, 0.17, 1.0, 'env_trunk', seg=10)
sphere((0, 0, 1.55), 0.85, 'env_leaf', seg=16, rings=10)
sphere((0.45, 0.2, 1.25), 0.55, 'env_leaf2', seg=14, rings=8)
sphere((-0.42, -0.25, 1.3), 0.5, 'env_leaf2', seg=14, rings=8)
for k in range(4):
    a = random.uniform(0, 6.28); sphere((0.8 * math.cos(a), 0.8 * math.sin(a), 1.5 + random.uniform(-0.2, 0.3)), 0.07, 'env_accent', seg=8, rings=5)
sphere((0.05, 0.35, 1.85), 0.45, 'env_leaf', seg=12, rings=8)
sphere((-0.2, -0.1, 2.2), 0.4, 'env_leaf', seg=12, rings=8)
for k in range(5):
    a = random.uniform(0, 6.28); sphere((0.75 * math.cos(a), 0.75 * math.sin(a) - 0.1, 1.3 + random.uniform(0, 0.5)), 0.08, 'red', seg=8, rings=5)
export('m_tree')
reset()
for (x, y, r) in ((0, 0, 0.45), (0.4, 0.1, 0.33), (-0.38, 0.05, 0.36)):
    sphere((x, y, r * 0.75), r, 'env_leaf2' if r < 0.4 else 'env_leaf', scl=(1, 1, 0.85), seg=12, rings=8)
for k in range(5):
    a = random.uniform(0, 6.28); sphere((0.42 * math.cos(a), 0.35 * math.sin(a), 0.45 + random.uniform(0, 0.15)), 0.06, random.choice(['env_accent', 'env_accent2', 'white']), seg=8, rings=5)
export('m_bush')
reset()
for k in range(7):
    x, y = random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5); h = random.uniform(0.2, 0.38)
    cyl((x, y, h / 2), 0.012, 0.012, h, 'green_dark', seg=5, smooth=False)
    c = random.choice(['env_accent', 'env_accent2', 'env_accent3', 'white'])
    for p in range(5):
        a = p * 2 * math.pi / 5
        sphere((x + 0.05 * math.cos(a), y + 0.05 * math.sin(a), h), 0.04, c, scl=(1, 1, 0.5), seg=6, rings=4)
    sphere((x, y, h + 0.01), 0.03, 'yellow', seg=6, rings=4)
export('m_flowers')
reset(); rock((0, 0, 0.18), 0.4); rock((0.35, 0.2, 0.1), 0.22); export('m_rock')

# ---------------- candy props
reset()
cyl((0, 0, 0.8), 0.05, 0.05, 1.6, 'white', seg=8)
for i in range(4):
    torus((0, 0, 1.75), 0.12 + i * 0.13, 0.07, 'env_accent' if i % 2 == 0 else 'env_snow', rot=(90, 0, 0), seg=22, rseg=6)
sphere((0, 0, 1.75), 0.1, 'env_accent', scl=(1, 0.5, 1), seg=10, rings=6)
export('c_lollipop')
reset()
lathe([(0.0, 0), (0.45, 0), (0.48, 0.08), (0.42, 0.4), (0.25, 0.62), (0.0, 0.7)], 'env_leaf2', seg=16)
for k in range(10):
    a = random.uniform(0, 6.28); z = random.uniform(0.1, 0.55); r = 0.45 - z * 0.5
    sphere((r * math.cos(a), r * math.sin(a), z), 0.03, 'white', seg=6, rings=3)
for s_ in (-1, 1):
    sphere((s_ * 0.1, -0.33, 0.3), 0.04, 'eye', scl=(1, 0.5, 1.2), seg=8, rings=5)
    sphere((s_ * 0.1 + 0.01, -0.35, 0.315), 0.012, 'white', seg=6, rings=3)
    sphere((s_ * 0.18, -0.29, 0.24), 0.03, 'blush', scl=(1.2, 0.4, 0.7), seg=6, rings=4)
sphere((0, -0.355, 0.24), 0.022, 'mouth', scl=(1.4, 0.5, 0.6), seg=8, rings=5)
export('c_gumdrop')
reset()
cyl((0, 0, 0.25), 0.1, 0.12, 0.5, 'env_trunk', seg=10)
for i in range(5):
    r = 0.75 - i * 0.13
    cyl((0, 0, 0.6 + i * 0.32), r, r * 0.65, 0.34, 'env_leaf' if i % 2 == 0 else 'env_snow', seg=16)
sphere((0, 0, 2.25), 0.13, 'env_accent2', seg=10, rings=6)
export('c_swirl')
reset()
lathe([(0.0, 0), (0.3, 0), (0.36, 0.35), (0.42, 0.38), (0.0, 0.38)], 'env_accent3', seg=14, smooth=False)
sphere((0, 0, 0.45), 0.38, 'env_snow', scl=(1, 1, 0.55), seg=14, rings=8)
sphere((0, 0, 0.62), 0.07, 'red', seg=8, rings=5)
export('c_cupcake')

# ---------------- snow props
reset()
cyl((0, 0, 0.25), 0.1, 0.13, 0.5, 'env_trunk', seg=8)
for i in range(3):
    r = 0.85 - i * 0.22; z = 0.75 + i * 0.55
    cyl((0, 0, z), r, 0.05, 0.9, 'env_leaf', seg=12, smooth=False)
    cyl((0, 0, z + 0.25), r * 0.55, 0.04, 0.42, 'env_snow', seg=12, smooth=False)
sphere((0, 0, 2.42), 0.12, 'env_snow', seg=8, rings=5)
for k in range(5):
    a = random.uniform(0, 6.28); sphere((0.5 * math.cos(a), 0.5 * math.sin(a), 0.9 + random.uniform(0, 0.8)), 0.05, random.choice(['red', 'yellow', 'cyan']), seg=6, rings=4)
export('s_pine')
reset()
disc((0, 0, 0.005), 0.5, 'env_ground2', seg=14)
sphere((0, 0, 0.35), 0.4, 'env_snow', seg=14, rings=10)
sphere((0, 0, 0.9), 0.28, 'env_snow', seg=14, rings=10)
sphere((0, 0, 1.3), 0.2, 'env_snow', seg=14, rings=10)
cyl((0, -0.27, 1.3), 0.035, 0.002, 0.2, 'orange', rot=(90, 0, 0), seg=8)
for s in (-1, 1):
    sphere((s * 0.07, -0.17, 1.37), 0.025, 'eye', seg=6, rings=4)
    cyl((s * 0.4, 0, 0.95), 0.015, 0.015, 0.45, 'brown_dark', rot=(0, s * 60, 0), seg=5)
torus((0, 0, 1.12), 0.2, 0.05, 'env_accent', seg=16, rseg=6)
box((0.1, -0.17, 1.0), (0.09, 0.04, 0.22), 'env_accent', rot=(10, 0, -12), bevel=0.02, segs=1)
for z in (0.75, 0.9, 1.0):
    sphere((0, -0.27 if z < 0.95 else -0.24, z if z != 1.0 else 0.62), 0.035, 'black', seg=6, rings=4)
for s_ in (-1, 1):
    sphere((s_ * 0.12, -0.15, 1.28), 0.03, 'blush', scl=(1.2, 0.4, 0.7), seg=6, rings=4)
for k in range(5):
    t = (k - 2) / 2.0
    sphere((t * 0.07, -0.185 + abs(t) * 0.01, 1.22 + abs(t) * 0.02), 0.012, 'black', seg=5, rings=3)
cyl((0, 0, 1.47), 0.13, 0.13, 0.2, 'black', seg=12); cyl((0, 0, 1.38), 0.21, 0.21, 0.03, 'black', seg=14)
export('s_snowman')
reset()
for k in range(4):
    h = random.uniform(0.6, 1.3); a = random.uniform(-25, 25); b = random.uniform(-25, 25)
    cyl((random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), h * 0.45), 0.12, 0.0, h, 'env_accent3', rot=(a, b, 0), seg=6, smooth=False)
export('s_crystal')
reset(); rock((0, 0, 0.18), 0.45); sphere((0, 0, 0.36), 0.35, 'env_snow', scl=(1, 1, 0.35), cut_below=0.0, seg=10, rings=5, smooth=False); export('s_rock')

# ---------------- background hills (shared, palette-coloured)
reset()
sphere((0, 0, 0), 6, 'hill', scl=(1.6, 1, 0.55), seg=20, rings=10, cut_below=0.0)
sphere((5, 2, 0), 4, 'hill2', scl=(1.4, 1, 0.6), seg=18, rings=9, cut_below=0.0)
export('hill')

# ---------------- gameplay props
reset()   # gate post (height 2.0), tinted by gate colour; trims use world accent colours
lathe([(0.0, 0.0), (0.3, 0.0), (0.32, 0.06), (0.3, 0.16), (0.22, 0.24), (0.16, 0.3), (0.0, 0.3)], 'tint_dark', seg=18)
torus((0, 0, 0.07), 0.3, 0.035, 'env_accent', seg=18, rseg=5)
cyl((0, 0, 1.0), 0.13, 0.15, 1.5, 'tint_white', seg=18)
for z in (0.45, 1.0, 1.55):
    torus((0, 0, z), 0.155, 0.035, 'env_accent2' if z == 1.0 else 'tint_light', seg=18, rseg=6)
for k in range(4):   # little studs
    a = k * math.pi / 2
    sphere((0.15 * math.cos(a), 0.15 * math.sin(a), 0.72), 0.03, 'white', seg=6, rings=4)
lathe([(0.0, 1.72), (0.2, 1.72), (0.24, 1.76), (0.2, 1.8), (0.0, 1.8)], 'tint_dark', seg=18)
sphere((0, 0, 1.98), 0.2, 'tint_light', seg=18, rings=12)
sphere((0.07, -0.1, 2.06), 0.06, 'white', seg=8, rings=5)          # orb highlight
star((0, 0, 2.27), 0.09, 0.04, 0.04, 'env_accent2', rot=(90, 0, 0))
export('gate_post')
reset()   # beam (stretched along X in game): rounded bar + light strip + trim
box((0, 0, 0), (1.0, 0.26, 0.26), 'tint_white', bevel=0.1, segs=3)
box((0, -0.135, 0.03), (0.98, 0.02, 0.07), 'white', bevel=0.01, segs=1)
box((0, 0, -0.12), (1.0, 0.2, 0.04), 'env_accent', bevel=0.015, segs=1)
export('gate_beam')

reset()   # spike roller, 1.8 m along X, rotate around X in game
cyl((0, 0, 0), 0.32, 0.32, 1.8, 'metal_dark', rot=(0, 90, 0), seg=14)
for s in (-1, 1):
    cyl((s * 0.92, 0, 0), 0.36, 0.36, 0.08, 'red', rot=(0, 90, 0), seg=14)
for i in range(6):
    for j in range(8):
        a = j * 2 * math.pi / 8 + (i % 2) * math.pi / 8
        x = -0.75 + i * 0.3
        cyl((x, 0.42 * math.cos(a), 0.42 * math.sin(a)), 0.07, 0.0, 0.2, 'metal', rot=(math.degrees(a) - 90, 0, 0), seg=6, smooth=False)
export('roller')

reset()   # fence segment 2 m along Y (lane divider)
for y in (0.0, 1.0, 2.0):
    if y < 2.0 or True:
        box((0, y, 0.4), (0.14, 0.14, 0.8), 'env_fence', bevel=0.03, segs=1)
        sphere((0, y, 0.85), 0.1, 'env_accent', seg=8, rings=5)
for z in (0.3, 0.6):
    box((0, 1.0, z), (0.08, 2.0, 0.1), 'env_fence', bevel=0.02, segs=1)
export('fence')

reset()   # boss arena floor (round platform, radius 7)
lathe([(0.0, 0.0), (7.0, 0.0), (7.0, 0.08), (0.0, 0.08)], 'env_road2', seg=40, smooth=False)
torus((0, 0, 0.08), 6.8, 0.18, 'env_curb_a', seg=48, rseg=6)
for i in range(3):
    torus((0, 0, 0.081), 1.5 + i * 1.6, 0.06, 'env_road', scl=(1, 1, 0.3), seg=40, rseg=4)
export('arena')

reset()   # flag on a pole
cyl((0, 0, 1.4), 0.04, 0.04, 2.8, 'metal', seg=8)
sphere((0, 0, 2.85), 0.08, 'gold', seg=8, rings=5)
bm = bmesh.new()
v = [bm.verts.new(p) for p in ((0, 0, 2.7), (0, 0, 2.1), (0.0, 0.9, 2.4))]
bm.faces.new(v); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.03)
_finish(bm, 'env_accent', False, 'flag')
export('flag')

reset()   # coin (for UI / pickups)
cyl((0, 0, 0), 0.25, 0.25, 0.06, 'gold', rot=(90, 0, 0), seg=20)
star((0, -0.035, 0), 0.13, 0.06, 0.02, 'gold_dark', rot=(90, 0, 0))
export('coin')
