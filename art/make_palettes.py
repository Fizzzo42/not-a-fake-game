# Generates assets/tex/palette_<world>.png (256x256, 8x8 cells of 32px) for each world theme.
import sys; sys.path.insert(0, '/workspace/not-a-fake-game/art')
from palette_def import CELLS, GRID
from PIL import Image
def h(s): s = s.lstrip('#'); return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))
BASE = {
 "skin": "#ffd9b8", "skin_shade": "#f2b994", "blush": "#ff8fa3", "eye": "#2b2140", "white": "#ffffff", "mouth": "#7a2e3b",
 "tint_white": "#ffffff", "tint_light": "#e6e6e6", "tint_mid": "#cfcfcf", "tint_dark": "#a3a3a3", "tint_deep": "#7d7d7d", "tint_pale": "#f4f4f4",
 "gold": "#ffc93c", "gold_dark": "#e09a1f", "gun_dark": "#3d3a4f", "gun_light": "#6f6b88", "orange": "#ff8a2b", "red": "#ff4d5e",
 "pink": "#ff9ccf", "purple": "#9b6bff", "purple_dark": "#6a43c9", "cream": "#fff2d6", "horn": "#fff0c2", "fang": "#ffffff",
 "metal": "#c9d3e6", "metal_dark": "#8a96b3", "boss_eye": "#fff4a3", "boss_glow": "#ff5a36", "cyan": "#38e1ff", "lime": "#9dff4a",
 "tint_glow": "#ffffff", "tint_black": "#4a4a4a",
 "brown": "#b4774a", "brown_dark": "#7f4f2e", "green": "#5fd36a", "green_dark": "#3a9a4c", "blue": "#4aa3ff", "navy": "#2e4a8f", "yellow": "#ffe45c", "rubber": "#2f2d3a",
 "shadow": "#000000", "wood": "#d9a066", "wood_dark": "#a86b3c", "black": "#1d1a26", "stripe_a": "#ff5d7a", "stripe_b": "#ffffff", "hill": "#000000", "hill2": "#000000",
}
WORLDS = {
 "meadow": {"env_ground": "#8fdc6a", "env_ground2": "#6cc456", "env_road": "#f7e3b5", "env_road2": "#efd39c", "env_curb_a": "#ff6b6b", "env_curb_b": "#ffffff",
            "env_leaf": "#5fd36a", "env_leaf2": "#3fae55", "env_trunk": "#b07a4f", "env_rock": "#b9c1d6", "env_rock2": "#8e98b3",
            "env_accent": "#ff8fb8", "env_accent2": "#ffe066", "env_accent3": "#9fd8ff", "env_snow": "#ffffff", "env_fence": "#fff3e0",
            "shadow": "#d8bd86", "hill": "#77cf61", "hill2": "#5bb84f"},
 "candy":  {"env_ground": "#ffb3d9", "env_ground2": "#ff94c8", "env_road": "#fff0f7", "env_road2": "#ffe0ef", "env_curb_a": "#7ee0d0", "env_curb_b": "#ffffff",
            "env_leaf": "#ff7ab8", "env_leaf2": "#c98bff", "env_trunk": "#ffffff", "env_rock": "#a6f0e0", "env_rock2": "#7fd8c4",
            "env_accent": "#ff5d7a", "env_accent2": "#ffe066", "env_accent3": "#8fd3ff", "env_snow": "#ffffff", "env_fence": "#ffd6ea",
            "shadow": "#f2bfd8", "hill": "#ffa3d1", "hill2": "#f28cc0"},
 "snow":   {"env_ground": "#eaf6ff", "env_ground2": "#cfe6f7", "env_road": "#d5e9fb", "env_road2": "#c2ddf5", "env_curb_a": "#4aa3ff", "env_curb_b": "#ffffff",
            "env_leaf": "#3f9f7a", "env_leaf2": "#2f7f63", "env_trunk": "#9a6a48", "env_rock": "#a9bdd6", "env_rock2": "#8299b8",
            "env_accent": "#ff6b6b", "env_accent2": "#ffb84a", "env_accent3": "#9ff0ff", "env_snow": "#ffffff", "env_fence": "#e6f2ff",
            "shadow": "#a7c3df", "hill": "#dcefff", "hill2": "#c3dcf2"},
}
C = 32
for w, over in WORLDS.items():
    col = dict(BASE); col.update(over)
    img = Image.new("RGB", (GRID * C, GRID * C))
    for r, row in enumerate(CELLS):
        for c, n in enumerate(row):
            img.paste(h(col[n]), (c * C, r * C, (c + 1) * C, (r + 1) * C))
    img.save(f"/workspace/not-a-fake-game/project/assets/tex/palette_{w}.png")
print("palettes ok")
