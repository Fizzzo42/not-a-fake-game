# Characters: chibi soldier (+ body for the commander), hats, Blorb enemy, Chonk brute, Grumblebot boss, barrel.
# Soldiers face Blender +Y (= Godot -Z, running away from the camera). Enemies face Blender -Y (towards the camera).
exec(open('/workspace/not-a-fake-game/art/scripts/lib.py').read())
import random, math
random.seed(4)

def soldier_core(face_details=True):
    disc((0, 0, 0.004), 0.17, 'shadow', scl=(1, 1.1, 1))
    for s in (-1, 1):
        sphere((s * 0.055, 0.01, 0.035), 0.045, 'gun_dark', scl=(1, 1.35, 0.75), seg=8, rings=5)
        sphere((s * 0.105, 0.03, 0.16), 0.038, 'tint_light', scl=(1, 1, 1.2), seg=8, rings=5)
        sphere((s * 0.15, 0, 0.34), 0.03, 'skin_shade', seg=6, rings=4)
        sphere((s * 0.054, 0.126, 0.345), 0.031, 'eye', scl=(0.88, 0.5, 1.18), seg=12, rings=8)
        sphere((s * 0.054 + 0.011, 0.142, 0.36), 0.0105, 'white', seg=8, rings=5)
        sphere((s * 0.054 - 0.008, 0.141, 0.332), 0.0055, 'white', seg=6, rings=4)
        box((s * 0.056, 0.128, 0.392), (0.036, 0.012, 0.009), 'brown_dark', rot=(0, s * -10, 0), bevel=0.004, segs=1)
        sphere((s * 0.088, 0.112, 0.315), 0.024, 'blush', scl=(1.2, 0.4, 0.7), seg=6, rings=4)
    sphere((0, 0, 0.14), 0.1, 'tint_mid', scl=(1.05, 0.95, 1.1), seg=12, rings=8)
    torus((0, 0, 0.115), 0.098, 0.014, 'brown_dark', scl=(1.05, 0.95, 1), seg=12, rseg=5)
    box((0, 0.095, 0.115), (0.03, 0.012, 0.026), 'gold')
    sphere((0.05, 0.13, 0.15), 0.03, 'skin', seg=8, rings=5)
    sphere((-0.04, 0.12, 0.165), 0.03, 'skin', seg=8, rings=5)
    box((0.02, 0.15, 0.165), (0.05, 0.17, 0.06), 'gun_dark', bevel=0.012, segs=1)
    box((0.02, 0.125, 0.115), (0.03, 0.04, 0.06), 'gun_light', bevel=0.008, segs=1)
    cyl((0.02, 0.25, 0.172), 0.018, 0.018, 0.06, 'gun_light', rot=(90, 0, 0), seg=8)
    cyl((0.02, 0.285, 0.172), 0.023, 0.023, 0.016, 'orange', rot=(90, 0, 0), seg=8)
    sphere((0, 0, 0.345), 0.148, 'skin', scl=(1.08, 1.02, 0.96), seg=20, rings=14)
    sphere((0, 0.139, 0.302), 0.015, 'mouth', scl=(1.4, 0.5, 0.55), seg=10, rings=6)
    sphere((0, 0.147, 0.296), 0.007, 'blush', scl=(1.4, 0.5, 0.6), seg=6, rings=4)
    box((0, -0.105, 0.165), (0.12, 0.07, 0.12), 'tint_dark', bevel=0.022, segs=1)
    box((0, -0.14, 0.2), (0.1, 0.022, 0.05), 'tint_deep', bevel=0.008, segs=1)
    cyl((0.04, -0.11, 0.27), 0.006, 0.006, 0.11, 'gun_dark', seg=6)
    sphere((0.04, -0.11, 0.33), 0.016, 'red', seg=8, rings=5)

def helmet():
    sphere((0, 0, 0.385), 0.158, 'tint_mid', scl=(1.08, 1.08, 0.9), cut_below=0.0, seg=16, rings=10)
    torus((0, 0, 0.388), 0.168, 0.017, 'tint_dark', scl=(1.08, 1.08, 1), seg=20, rseg=6)
    star((0, 0.163, 0.435), 0.032, 0.014, 0.014, 'gold', rot=(80, 0, 0))

def hair():
    sphere((0, -0.012, 0.35), 0.151, 'brown_dark', scl=(1.08, 1.03, 0.97), cut_below=0.3, seg=16, rings=10)
    for s in (-1, 0, 1):
        sphere((s * 0.05, 0.11, 0.43), 0.045, 'brown_dark', scl=(1.1, 0.6, 0.6), rot=(0, 0, s * 15), seg=8, rings=5)

reset(); soldier_core(); helmet(); export('soldier')
reset(); soldier_core(); hair(); export('commander')

# --- hats (same origin as the soldier) ---
reset(); helmet(); export('hat_helmet')
reset()
sphere((0, 0, 0.405), 0.152, 'red', scl=(1.07, 1.07, 0.78), cut_below=0.0, seg=18, rings=12)
sphere((0, 0.14, 0.41), 0.095, 'red', scl=(1.15, 1.0, 0.12), seg=14, rings=6)
sphere((0, 0, 0.525), 0.02, 'white', seg=8, rings=5)
box((0, 0.14, 0.47), (0.08, 0.02, 0.05), 'white', rot=(-30, 0, 0), bevel=0.01)
export('hat_cap')
reset()
sphere((0, 0, 0.395), 0.157, 'purple', scl=(1.07, 1.07, 0.98), cut_below=0.0, seg=18, rings=12)
torus((0, 0, 0.4), 0.165, 0.028, 'purple_dark', scl=(1.07, 1.07, 1), seg=20, rseg=8)
sphere((0, 0, 0.56), 0.05, 'pink', seg=12, rings=8)
export('hat_beanie')
reset()
cyl((0, 0, 0.5), 0.115, 0.125, 0.07, 'gold', seg=20, caps=False)
torus((0, 0, 0.466), 0.12, 0.012, 'gold_dark', seg=20, rseg=6)
import math as _m
for i in range(5):
    a = _m.pi / 2 + i * 2 * _m.pi / 5
    x, y = 0.12 * _m.cos(a), 0.12 * _m.sin(a)
    cyl((x, y, 0.565), 0.032, 0.002, 0.07, 'gold', seg=8)
    sphere((x, y, 0.605), 0.014, 'gold_dark', seg=6, rings=4)
for i, c in enumerate(('red', 'cyan', 'lime')):
    a = _m.pi / 2 + (i - 1) * 0.7
    sphere((0.126 * _m.cos(a), 0.126 * _m.sin(a), 0.5), 0.02, c, seg=8, rings=5)
export('hat_crown')
reset()
torus((0, 0, 0.46), 0.14, 0.012, 'pink', rot=(90, 0, 90), scl=(1, 1, 1), seg=20, rseg=6)
for s in (-1, 1):
    sphere((s * 0.06, 0, 0.6), 0.045, 'white', scl=(1, 0.6, 3.0), rot=(0, s * 12, 0), seg=12, rings=8)
    sphere((s * 0.062, 0.022, 0.6), 0.028, 'pink', scl=(1, 0.4, 2.6), rot=(0, s * 12, 0), seg=10, rings=6)
export('hat_bunny')
reset()
cols = ['stripe_a', 'stripe_b', 'yellow', 'stripe_b']
for i in range(4):
    r1 = 0.1 * (1 - i / 4); r2 = 0.1 * (1 - (i + 1) / 4) + 0.003
    cyl((0.0, 0, 0.49 + 0.06 * i + 0.03), r1, r2, 0.06, cols[i], seg=16, caps=(i == 0), rot=(0, 0, 0))
sphere((0, 0, 0.73), 0.03, 'yellow', seg=10, rings=6)
export('hat_party')
reset()
sphere((0, 0, 0.39), 0.158, 'green', scl=(1.08, 1.08, 0.92), cut_below=0.0, seg=18, rings=12)
for s in (-1, 1):
    sphere((s * 0.075, 0.03, 0.53), 0.05, 'green', seg=12, rings=8)
    sphere((s * 0.075, 0.07, 0.54), 0.034, 'white', scl=(1, 0.6, 1), seg=10, rings=6)
    sphere((s * 0.075, 0.09, 0.54), 0.018, 'eye', scl=(1, 0.5, 1), seg=8, rings=5)
sphere((0, 0.15, 0.42), 0.05, 'blush', scl=(1.6, 0.3, 0.3), seg=10, rings=5)
export('hat_frog')

# --- Blorb (small enemy) ---
def blorb(k=1.0, extras=False):
    disc((0, 0, 0.004), 0.21 * k, 'shadow', scl=(1, 1, 1))
    for s in (-1, 1):
        sphere((s * 0.08 * k, -0.02 * k, 0.03 * k), 0.05 * k, 'tint_dark', scl=(1, 1.3, 0.7), seg=10, rings=6)
        cyl((s * 0.105 * k, 0, 0.36 * k), 0.035 * k, 0.004 * k, 0.11 * k, 'horn', rot=(0, s * 28, 0), seg=10)
        sphere((s * 0.07 * k, -0.162 * k, 0.25 * k), 0.052 * k, 'white', scl=(1, 0.5, 1.1), seg=12, rings=8)
        sphere((s * 0.064 * k, -0.186 * k, 0.243 * k), 0.026 * k, 'eye', scl=(1, 0.5, 1), seg=8, rings=6)
        sphere((s * 0.07 * k, -0.197 * k, 0.255 * k), 0.008 * k, 'white', seg=6, rings=4)
        box((s * 0.07 * k, -0.18 * k, 0.315 * k), (0.075 * k, 0.02 * k, 0.022 * k), 'tint_black', rot=(0, -s * 22, 0), bevel=0.006 * k, segs=1)
        cyl((s * 0.022 * k, -0.19 * k, 0.168 * k), 0.011 * k, 0.001 * k, 0.026 * k, 'fang', rot=(180, 0, 0), seg=6)
        sphere((s * 0.19 * k, -0.02 * k, 0.17 * k), 0.04 * k, 'tint_mid', scl=(1, 1, 1.2), seg=8, rings=5)
    sphere((0, 0, 0.2 * k), 0.2 * k, 'tint_mid', scl=(1, 0.95, 0.92), seg=16, rings=10)
    sphere((0, -0.1 * k, 0.16 * k), 0.13 * k, 'tint_pale', scl=(1, 0.6, 0.9), seg=12, rings=8)
    sphere((0, -0.178 * k, 0.17 * k), 0.04 * k, 'mouth', scl=(1.3, 0.4, 0.6), seg=10, rings=6)
reset(); blorb(); export('blorb')
# candy world: gumdrop blob with sprinkles + licked-lollipop tongue
reset(); blorb()
for i in range(14):
    a = random.uniform(0, 6.28); z = random.uniform(0.2, 0.36); r = 0.2 * math.sqrt(max(0.0, 1 - ((z - 0.2) / 0.19) ** 2)) + 0.004
    box((r * math.cos(a), r * math.sin(a), z), (0.035, 0.011, 0.011), random.choice(['yellow', 'cyan', 'white', 'lime', 'red']), rot=(random.uniform(0, 90), random.uniform(0, 90), math.degrees(a)))
sphere((0, 0, 0.385), 0.03, 'red', seg=8, rings=5)
sphere((0.03, -0.19, 0.15), 0.022, 'pink', scl=(1, 1.4, 0.5), seg=8, rings=5)
export('blorb_candy')
# snow world: fluffy yeti blob with fur tufts and earmuffs
reset(); blorb()
for i in range(13):
    a = random.uniform(0, 6.28); z = random.uniform(0.08, 0.34)
    rr = 0.2 * math.sqrt(max(0.0, 1 - ((z - 0.2) / 0.2) ** 2))
    if math.sin(a) < -0.6 and 0.12 < z < 0.33: continue  # keep the face clear
    sphere((rr * math.cos(a), rr * math.sin(a) * 0.95, z), 0.05, 'white', scl=(1, 1, 0.8), seg=7, rings=4)
torus((0, 0, 0.3), 0.2, 0.016, 'navy', rot=(90, 0, 0), scl=(1, 1, 1), seg=18, rseg=5)
for s_ in (-1, 1):
    sphere((s_ * 0.2, 0, 0.27), 0.055, 'pink', seg=10, rings=6)
export('blorb_snow')
reset(); blorb(2.4)
k = 2.4
sphere((0, 0, 0.36 * k), 0.17 * k, 'metal', scl=(1.05, 1.05, 0.8), cut_below=0.15, seg=16, rings=10)
cyl((0, 0, 0.52 * k), 0.04 * k, 0.002, 0.1 * k, 'metal_dark', seg=8)
for s in (-1, 1):
    sphere((s * 0.19 * k, 0, 0.27 * k), 0.07 * k, 'metal', scl=(1, 1, 0.7), cut_below=-0.2, seg=12, rings=8)
# club
cyl((0.23 * k, -0.06 * k, 0.28 * k), 0.025 * k, 0.05 * k, 0.32 * k, 'wood', rot=(-20, 25, 0), seg=10)
sphere((0.29 * k, -0.11 * k, 0.43 * k), 0.06 * k, 'wood_dark', seg=10, rings=6)
export('chonk')

# --- Grumblebot boss ---
reset()
disc((0, 0, 0.006), 1.5, 'shadow', seg=24)
for s in (-1, 1):
    box((s * 0.78, 0, 0.28), (0.42, 1.35, 0.5), 'rubber', bevel=0.16, segs=3)
    for yy in (-0.45, 0, 0.45):
        cyl((s * 1.0, yy, 0.28), 0.17, 0.17, 0.06, 'metal_dark', rot=(0, 90, 0), seg=14)
    sphere((s * 1.12, 0, 1.55), 0.3, 'tint_dark', seg=14, rings=10)
    cyl((s * 1.25, -0.15, 1.2), 0.12, 0.12, 0.45, 'metal_dark', rot=(20, 0, 0), seg=10)
    sphere((s * 1.32, -0.32, 0.92), 0.34, 'tint_dark', scl=(1, 1.05, 0.9), seg=16, rings=10)
    sphere((s * 1.08, -0.3, 1.95), 0.12, 'boss_glow', seg=10, rings=6)
    box((s * 0.3, -0.86, 2.08), (0.55, 0.16, 0.13), 'metal_dark', rot=(0, s * 16, 0), bevel=0.05)
sphere((0, 0, 1.4), 1.0, 'tint_mid', scl=(1.1, 1, 0.95), seg=26, rings=16)
sphere((0, -0.6, 1.0), 0.5, 'metal', scl=(1.1, 0.5, 0.65), seg=16, rings=10)
box((0, -0.86, 0.98), (0.55, 0.12, 0.18), 'black', bevel=0.05)
for i in range(4):
    box((-0.18 + i * 0.12, -0.93, 1.05), (0.07, 0.04, 0.06), 'white', bevel=0.015)
torus((0, -0.85, 1.62), 0.37, 0.08, 'metal_dark', rot=(90, 0, 0), seg=24, rseg=8)
sphere((0, -0.82, 1.62), 0.37, 'boss_eye', scl=(1, 0.42, 1), seg=18, rings=12)
sphere((0, -0.96, 1.58), 0.15, 'eye', scl=(1, 0.35, 1.2), seg=12, rings=8)
sphere((0.06, -1.0, 1.66), 0.04, 'white', seg=8, rings=5)
cyl((0, 0, 2.5), 0.03, 0.03, 0.4, 'metal_dark', seg=8)
sphere((0, 0, 2.74), 0.11, 'boss_glow', seg=12, rings=8)
for s in (-1, 0, 1):
    cyl((s * 0.38, 0.05, 2.32 - abs(s) * 0.08), 0.12, 0.003, 0.3, 'gold', rot=(0, s * 20, 0), seg=10)
for a in range(6):
    import math as _m
    ang = _m.pi + 0.3 + a * 0.5
    sphere((0.48 * _m.cos(ang) * 1.1, -0.84, 1.0 + 0.3 * _m.sin(ang) * 0 + (0.18 if a in (0, 5) else -0.18 if a in (2, 3) else 0)), 0.03, 'metal_dark', seg=6, rings=4)
for s in (-1, 1):
    box((s * 0.32, -0.95, 2.02), (0.42, 0.1, 0.1), 'black', rot=(0, s * -24, 0), bevel=0.04, segs=2)   # angry brow
    sphere((s * 0.62, -0.72, 1.32), 0.1, 'blush', scl=(1.2, 0.35, 0.7), seg=10, rings=6)               # rosy cheeks
    sphere((s * 0.98, -0.1, 1.95), 0.32, 'gold', scl=(1.1, 1.1, 0.6), cut_below=-0.1, seg=16, rings=10)  # shoulder pads
    for k in range(3):
        sphere((s * (0.75 + k * 0.1), -0.55 + k * 0.02, 2.1 - k * 0.12), 0.035, 'metal_dark', seg=6, rings=4)
torus((0, 0, 0.72), 0.95, 0.07, 'brown_dark', scl=(1.1, 1, 1), seg=28, rseg=6)
box((0, -0.97, 0.72), (0.26, 0.06, 0.18), 'gold', bevel=0.03, segs=1)
sphere((0.5, -0.82, 0.62), 0.09, 'wood', scl=(1, 0.6, 1.4), seg=8, rings=5)   # wrench pouch
star((-0.5, -0.86, 0.66), 0.09, 0.04, 0.03, 'gold', rot=(90, 0, 0))
export('boss')

# --- Number barrel --- (cute grumpy barrel with staves, riveted bands and a face)
reset()
disc((0, 0, 0.004), 0.38, 'shadow', seg=18)
lathe([(0.0, 0.0), (0.3, 0.0), (0.335, 0.12), (0.36, 0.45), (0.335, 0.78), (0.3, 0.9), (0.0, 0.9)], 'tint_mid', seg=24)
import math as _mm
for k in range(12):   # stave grooves
    a = k * 2 * _mm.pi / 12
    box((0.352 * _mm.cos(a), 0.352 * _mm.sin(a), 0.45), (0.012, 0.012, 0.72), 'tint_dark', rot=(0, 0, _mm.degrees(a)))
for z, R in ((0.14, 0.338), (0.76, 0.338)):
    torus((0, 0, z), R, 0.03, 'metal_dark', seg=24, rseg=6)
    for k in range(8):
        a = k * 2 * _mm.pi / 8 + 0.2
        sphere(((R + 0.025) * _mm.cos(a), (R + 0.025) * _mm.sin(a), z), 0.018, 'metal', seg=6, rings=4)
disc((0, 0, 0.902), 0.29, 'tint_dark', seg=22)
cyl((0, 0, 0.92), 0.05, 0.05, 0.04, 'metal', seg=10)   # bung
for s in (-1, 1):   # face
    sphere((s * 0.1, -0.33, 0.5), 0.055, 'white', scl=(1, 0.45, 1.15), seg=12, rings=8)
    sphere((s * 0.095, -0.355, 0.49), 0.03, 'eye', scl=(1, 0.5, 1.1), seg=10, rings=6)
    sphere((s * 0.1 + 0.012, -0.37, 0.505), 0.01, 'white', seg=6, rings=4)
    box((s * 0.1, -0.345, 0.585), (0.09, 0.02, 0.022), 'black', rot=(0, s * 18, 0), bevel=0.008, segs=1)
    sphere((s * 0.18, -0.3, 0.42), 0.035, 'blush', scl=(1.2, 0.4, 0.7), seg=8, rings=5)
sphere((0, -0.35, 0.38), 0.03, 'mouth', scl=(1.5, 0.45, 0.6), seg=10, rings=6)
cyl((0.02, -0.365, 0.36), 0.009, 0.001, 0.02, 'fang', rot=(180, 0, 0), seg=6)
star((0, -0.2, 1.0), 0.08, 0.035, 0.03, 'yellow', rot=(90, 0, 0))   # sparkle on the lid
export('barrel')
