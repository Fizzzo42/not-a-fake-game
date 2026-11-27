# Shared palette definition: 8x8 cells. Columns 6-7 are TINT cells (greys, multiplied by a per-instance tint in the shader).
# Names starting with env_ change per world (meadow / candy / snow palettes).
GRID = 8
CELLS = [
 # row 0: characters
 ["skin", "skin_shade", "blush", "eye", "white", "mouth", "tint_white", "tint_light"],
 # row 1
 ["gold", "gold_dark", "gun_dark", "gun_light", "orange", "red", "tint_mid", "tint_dark"],
 # row 2
 ["pink", "purple", "purple_dark", "cream", "horn", "fang", "tint_deep", "tint_pale"],
 # row 3: metals / misc
 ["metal", "metal_dark", "boss_eye", "boss_glow", "cyan", "lime", "tint_glow", "tint_black"],
 # row 4: hats / props
 ["brown", "brown_dark", "green", "green_dark", "blue", "navy", "yellow", "rubber"],
 # row 5: env 1
 ["env_ground", "env_ground2", "env_road", "env_road2", "env_curb_a", "env_curb_b", "env_leaf", "env_leaf2"],
 # row 6: env 2
 ["env_trunk", "env_rock", "env_rock2", "env_accent", "env_accent2", "env_accent3", "env_snow", "env_fence"],
 # row 7: misc
 ["shadow", "wood", "wood_dark", "black", "stripe_a", "stripe_b", "hill", "hill2"],
]
POS = {n: (c, r) for r, row in enumerate(CELLS) for c, n in enumerate(row)}
def uv(name):
    c, r = POS[name]
    return ((c + 0.5) / GRID, 1.0 - (r + 0.5) / GRID)  # Blender UV (v up); glTF export flips to row-from-top
