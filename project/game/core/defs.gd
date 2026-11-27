class_name Defs
extends RefCounted
## Static game data: upgrades, weapons, hats, colours, worlds. Pure data so a server could share it later.

const SQUAD_COLORS := [Color("4aa3ff"), Color("5fd36a"), Color("ff8a2b"), Color("ff5d8f"), Color("9b6bff"), Color("ffd23c"), Color("38e1c8"), Color("f2f2f2")]
const BASE_START := 5

const UPGRADES := [
	{"id": "squad", "name": "Bigger Squad", "desc": "+1 soldier at the start", "max": 15, "base": 40, "growth": 1.33, "icon": "squad"},
	{"id": "power", "name": "Firepower", "desc": "+10% damage", "max": 20, "base": 50, "growth": 1.28, "icon": "power"},
	{"id": "rate", "name": "Rapid Fire", "desc": "+8% fire rate", "max": 20, "base": 50, "growth": 1.28, "icon": "rate"},
	{"id": "armor", "name": "Comfy Helmets", "desc": "-4% troops lost in fights", "max": 10, "base": 90, "growth": 1.38, "icon": "armor"},
	{"id": "range", "name": "Long Shots", "desc": "+1 m shooting range", "max": 6, "base": 80, "growth": 1.5, "icon": "range"},
	{"id": "loot", "name": "Lucky Coins", "desc": "+10% coins per level", "max": 10, "base": 70, "growth": 1.4, "icon": "loot"},
]

const WEAPONS := [
	{"id": "pea", "name": "Pea Popper", "mult": 1.0, "stars": 0, "cost": 0, "color": Color("ffae1a"), "fx": "streak", "desc": "Trusty toy blaster."},
	{"id": "bubble", "name": "Bubble Blaster", "mult": 1.25, "stars": 5, "cost": 300, "color": Color("5cd8ff"), "fx": "bubble", "desc": "Soapy, bouncy, surprisingly strong."},
	{"id": "star", "name": "Star Shooter", "mult": 1.55, "stars": 14, "cost": 900, "color": Color("ffc21a"), "fx": "star", "desc": "Fires spinning lucky stars."},
	{"id": "confetti", "name": "Confetti Cannon", "mult": 1.9, "stars": 26, "cost": 2000, "color": Color("ff7ab8"), "fx": "confetti", "desc": "Every shot is a party."},
	{"id": "rainbow", "name": "Rainbow Zapper", "mult": 2.4, "stars": 40, "cost": 4000, "color": Color("ffffff"), "fx": "rainbow", "desc": "The legendary rainbow beam."},
]

const HATS := [
	{"id": "helmet", "name": "Classic Helmet", "stars": 0},
	{"id": "cap", "name": "Red Cap", "stars": 0},
	{"id": "beanie", "name": "Cozy Beanie", "stars": 3},
	{"id": "frog", "name": "Froggy Hat", "stars": 10},
	{"id": "bunny", "name": "Bunny Ears", "stars": 20},
	{"id": "party", "name": "Party Hat", "stars": 32},
	{"id": "crown", "name": "Royal Crown", "stars": 48},
]

const WORLDS := [
	{"name": "Meadow Mayhem", "palette": "meadow", "props": ["m_tree", "m_bush", "m_flowers", "m_rock"], "enemy": Color("b06bff"), "boss": Color("ff8a5b"),
		"sky_top": Color("6ec6ff"), "sky_bottom": Color("dff4ff"), "fog": Color("d6efff")},
	{"name": "Candy Canyon", "palette": "candy", "props": ["c_lollipop", "c_gumdrop", "c_swirl", "c_cupcake"], "enemy": Color("4fc98a"), "boss": Color("ff6fa8"),
		"sky_top": Color("ffa6d6"), "sky_bottom": Color("fff0f8"), "fog": Color("ffe3f1")},
	{"name": "Frosty Fort", "palette": "snow", "props": ["s_pine", "s_snowman", "s_crystal", "s_rock"], "enemy": Color("ff7a5c"), "boss": Color("5aa8ff"),
		"sky_top": Color("7fb4ff"), "sky_bottom": Color("eef6ff"), "fog": Color("e4f0ff")},
]

static func upgrade_cost(u: Dictionary, level: int) -> int:
	return int(round(float(u.base) * pow(float(u.growth), level) / 5.0)) * 5

static func weapon(id: String) -> Dictionary:
	for w in WEAPONS:
		if w.id == id: return w
	return WEAPONS[0]

static func hat(id: String) -> Dictionary:
	for h in HATS:
		if h.id == id: return h
	return HATS[0]

## Run stats from persistent progression (upgrades + equipped weapon).
static func stats_for(progress: Dictionary) -> Dictionary:
	var up: Dictionary = progress.get("upgrades", {})
	var w := weapon(progress.get("weapon", "pea"))
	return {
		"start": BASE_START + int(up.get("squad", 0)),
		"dmg": (1.0 + 0.10 * int(up.get("power", 0))) * float(w.mult),
		"rate": 1.0 + 0.08 * int(up.get("rate", 0)),
		"armor": 0.04 * int(up.get("armor", 0)),
		"range": float(up.get("range", 0)),
		"coin": 1.0 + 0.10 * int(up.get("loot", 0)),
	}

static func base_stats() -> Dictionary:
	return stats_for({})
