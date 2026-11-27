class_name Levels
extends RefCounted
## Hand-designed puzzle levels. Event formats (d = metres along the track, x = lateral -4..4):
##   ["gates", d, [[op, value, {w, x, shoot}], ...], {move, freq, seesaw}]   op: + - x / gun
##   ["enemy", d, x, count, "blorb"|"chonk", "rush"|"guard"]
##   ["barrel", d, x, hp, [op, value]]        op: + x gun coin
##   ["roller", d, x0, x1, move_amplitude]
##   ["wall", d0, d1, x]                       lane divider fence the squad cannot cross
## s2 / s3 = survivors needed for 2 / 3 stars (verified with tests/solve.gd on base stats).

static var _cache: Array = []

static func all() -> Array:
	if _cache.is_empty():
		_cache = _build()
	return _cache

static func get_level(id: int) -> Dictionary:
	return all()[id - 1]

static func count() -> int:
	return all().size()

static func _build() -> Array:
	var L := []
	# ---------------- WORLD 1: Meadow Mayhem ----------------
	L.append({"name": "Boot Camp", "world": 0, "length": 120, "s2": 20, "s3": 30,
		"boss": {"hp": 120, "speed": 1.0, "bite": 2},
		"tips": [[1, "Drag left & right to steer"], [9, "Run through BLUE gates!"], [27, "Your squad shoots by itself"], [62, "Shoot barrels for bonus troops"], [82, "x3 beats +10 when your squad is big!"], [118, "Boss! Shoot it before it reaches you!"]],
		"hint": "Steer into blue gates and keep your squad big.",
		"events": [
			["gates", 15, [["+", 5], ["-", 2]]],
			["enemy", 35, 0, 6],
			["gates", 52, [["x", 2], ["+", 3]]],
			["barrel", 70, -2.2, 12, ["+", 8]],
			["gates", 88, [["+", 10], ["x", 3]]],
			["enemy", 104, 0, 15],
		]})
	L.append({"name": "Order Matters", "world": 0, "length": 140, "s2": 30, "s3": 45,
		"boss": {"hp": 600, "speed": 1.0, "bite": 3},
		"tips": [[5, "Add first, multiply later!"]],
		"hint": "Adding before multiplying gives way more troops.",
		"events": [
			["gates", 15, [["+", 10], ["x", 2]]],
			["gates", 38, [["x", 3], ["+", 10]]],
			["enemy", 60, 0, 44],
			["gates", 80, [["+", 6], ["x", 2]]],
			["enemy", 100, -2, 36, "blorb", "guard"],
			["barrel", 100, 2, 25, ["+", 15]],
			["gates", 118, [["-", 10], ["/", 2]]],
		]})
	L.append({"name": "Sharpshooter", "world": 0, "length": 150, "s2": 40, "s3": 60,
		"boss": {"hp": 450, "speed": 1.0, "bite": 3},
		"tips": [[5, "Aim at RED gates to shoot them blue!"], [52, "Even multipliers grow when shot"]],
		"hint": "Steer early towards a red gate - your bullets flip its number.",
		"events": [
			["gates", 20, [["+", 2], ["-", 4, {"shoot": 1.5}]]],
			["enemy", 40, 0, 12],
			["gates", 60, [["x", 2, {"shoot": 0.04}], ["+", 8]]],
			["barrel", 78, 2, 30, ["gun", 1]],
			["enemy", 95, -1.5, 25],
			["gates", 112, [["-", 5, {"shoot": 0.6}], ["x", 2]]],
			["enemy", 130, 0, 30],
		]})
	L.append({"name": "Pick a Path", "world": 0, "length": 170, "s2": 50, "s3": 80,
		"boss": {"hp": 650, "speed": 1.0, "bite": 4},
		"tips": [[18, "The fence splits the road - choose wisely!"]],
		"hint": "Look down both paths before you commit.",
		"events": [
			["gates", 15, [["+", 6], ["x", 2]]],
			["wall", 25, 95, 0],
			["barrel", 40, -2, 20, ["+", 10]],
			["enemy", 45, 2, 8],
			["gates", 55, [["-", 5], ["x", 2]]],
			["enemy", 65, -2, 25, "blorb", "guard"],
			["gates", 82, [["x", 3], ["+", 15]]],
			["enemy", 110, 0, 40],
			["gates", 130, [["+", 20], ["x", 2]]],
		]})
	L.append({"name": "Firepower", "world": 0, "length": 160, "s2": 25, "s3": 40,
		"boss": {"hp": 800, "speed": 1.1, "bite": 4},
		"tips": [[8, "GUN gates make every soldier stronger"]],
		"hint": "This boss is tough: grab GUN upgrades, not just troops.",
		"events": [
			["gates", 15, [["gun", 1], ["+", 8]]],
			["enemy", 35, 0, 10],
			["gates", 55, [["x", 2], ["gun", 1]]],
			["barrel", 75, -2, 25, ["+", 10]],
			["barrel", 75, 2, 25, ["gun", 1]],
			["gates", 100, [["+", 12], ["x", 2]]],
			["enemy", 120, 0, 30],
		]})
	L.append({"name": "Rolling Trouble", "world": 0, "length": 180, "s2": 45, "s3": 75,
		"boss": {"hp": 900, "speed": 1.0, "bite": 4, "minions": 6, "every": 4.0},
		"tips": [[10, "Dodge the spike rollers!"], [28, "These gates move - time it!"], [160, "Shoot the minions or dodge them!"]],
		"hint": "Rollers only hit the part of your squad they touch.",
		"events": [
			["roller", 20, -4, -0.4],
			["gates", 38, [["x", 2, {"w": 2.6}], ["+", 6, {"w": 2.6}]], {"move": 1.2, "freq": 0.45}],
			["roller", 52, 0.4, 4],
			["barrel", 60, -2.5, 15, ["+", 8]],
			["enemy", 72, 0, 12],
			["gates", 90, [["+", 10], ["x", 3], ["-", 8]]],
			["roller", 106, -1.6, 1.6, 2.0],
			["enemy", 124, -2, 20, "blorb", "guard"],
			["barrel", 124, 2, 30, ["x", 2]],
			["gates", 148, [["+", 15], ["x", 2]]],
			["enemy", 166, 0, 35],
		]})
	# ---------------- WORLD 2: Candy Canyon ----------------
	L.append({"name": "Seesaw Sweets", "world": 1, "length": 160, "s2": 50, "s3": 90,
		"boss": {"hp": 3300, "speed": 1.0, "bite": 5},
		"tips": [[6, "Seesaw gates: shooting one drains the other!"]],
		"hint": "Pick a side early and keep shooting it - it steals from the other gate.",
		"events": [
			["gates", 20, [["+", 4, {"shoot": 0.9}], ["+", 4, {"shoot": 0.9}]], {"seesaw": true}],
			["enemy", 42, -2, 45, "blorb", "guard"],
			["barrel", 42, 2, 25, ["+", 10]],
			["gates", 60, [["x", 2, {"shoot": 0.03}], ["/", 2, {"shoot": 0.03}]], {"seesaw": true}],
			["barrel", 78, -2, 30, ["+", 15]],
			["barrel", 78, 2, 30, ["gun", 1]],
			["enemy", 98, 0, 105],
			["gates", 118, [["+", 10, {"shoot": 0.5}], ["-", 10, {"shoot": 0.5}]], {"seesaw": true}],
			["enemy", 138, 0, 120],
		]})
	L.append({"name": "Chonky Charge", "world": 1, "length": 160, "s2": 50, "s3": 90,
		"boss": {"hp": 1300, "speed": 1.0, "bite": 5},
		"tips": [[25, "Chonks are tanky - shoot them before they smash you!"]],
		"hint": "Chonks hit hard. More firepower melts them before contact.",
		"events": [
			["gates", 15, [["+", 8], ["x", 2]]],
			["enemy", 35, 0, 1, "chonk"],
			["gates", 52, [["x", 2], ["+", 10]]],
			["enemy", 72, -2, 2, "chonk", "guard"],
			["enemy", 72, 2, 22, "blorb", "guard"],
			["gates", 92, [["gun", 1], ["x", 2]]],
			["enemy", 112, 0, 3, "chonk"],
			["gates", 130, [["+", 20], ["x", 2]]],
			["enemy", 147, 0, 45],
		]})
	L.append({"name": "Divide & Conquer", "world": 1, "length": 160, "s2": 60, "s3": 110,
		"boss": {"hp": 1500, "speed": 1.0, "bite": 6},
		"tips": [[30, "Sometimes the least bad gate is the best gate"]],
		"hint": "Divide hurts big squads, minus hurts small ones. Count first!",
		"events": [
			["gates", 15, [["x", 3], ["+", 12]]],
			["gates", 35, [["-", 10], ["/", 2]]],
			["enemy", 50, 0, 6],
			["gates", 68, [["x", 4], ["+", 30]]],
			["gates", 88, [["/", 2], ["-", 25]]],
			["enemy", 105, 0, 22],
			["gates", 125, [["x", 3], ["+", 40]]],
			["enemy", 145, 0, 50],
		]})
	L.append({"name": "Sweet Routes", "world": 1, "length": 170, "s2": 70, "s3": 120,
		"boss": {"hp": 1800, "speed": 1.0, "bite": 6},
		"tips": [[15, "Three paths. Read them all before you pick!"]],
		"hint": "The safest lane isn't always the strongest one.",
		"events": [
			["gates", 15, [["+", 10], ["x", 2], ["+", 5]]],
			["wall", 25, 100, -1.34],
			["wall", 25, 100, 1.34],
			["barrel", 40, -2.67, 30, ["x", 2]],
			["enemy", 60, -2.67, 20, "blorb", "guard"],
			["enemy", 45, 0, 8, "blorb", "guard"],
			["enemy", 50, 2.67, 1, "chonk", "guard"],
			["gates", 75, [["x", 2], ["+", 15], ["x", 3]]],
			["enemy", 90, 0, 14, "blorb", "guard"],
			["roller", 90, 1.5, 4.0],
			["enemy", 115, 0, 55],
			["gates", 135, [["+", 25], ["x", 2]]],
			["enemy", 155, 0, 50],
		]})
	L.append({"name": "Gummy Gauntlet", "world": 1, "length": 190, "s2": 60, "s3": 110,
		"boss": {"hp": 2200, "speed": 1.05, "bite": 6},
		"tips": [[10, "Wave after wave - balance troops and firepower"]],
		"hint": "Too few guns and the waves eat you. Too few troops and the boss does.",
		"events": [
			["gates", 15, [["+", 12], ["gun", 1]]],
			["enemy", 32, 0, 15],
			["gates", 48, [["x", 2], ["gun", 1]]],
			["enemy", 64, -1.5, 25],
			["enemy", 76, 1.5, 25],
			["gates", 94, [["x", 2], ["+", 25]]],
			["enemy", 110, 0, 2, "chonk"],
			["barrel", 120, -2.2, 60, ["gun", 1]],
			["barrel", 120, 2.2, 60, ["+", 30]],
			["enemy", 138, 0, 60],
			["gates", 158, [["x", 2], ["+", 40]]],
			["enemy", 176, 0, 80],
		]})
	L.append({"name": "Candy King", "world": 1, "length": 170, "s2": 60, "s3": 110,
		"boss": {"hp": 2600, "speed": 0.95, "bite": 7, "minions": 10, "every": 3.5},
		"tips": [[150, "The boss calls minions - keep firing!"]],
		"hint": "Bring a big squad AND big guns to the King.",
		"events": [
			["gates", 15, [["x", 2], ["+", 8, {"shoot": 0.8}]]],
			["enemy", 34, 0, 12],
			["gates", 52, [["+", 15], ["x", 2], ["gun", 1]]],
			["roller", 68, -4, -1.2],
			["roller", 68, 1.2, 4],
			["enemy", 84, 0, 30],
			["gates", 102, [["x", 3, {"w": 2.4}], ["gun", 1, {"w": 2.4}]], {"move": 1.3, "freq": 0.4}],
			["enemy", 120, 0, 2, "chonk"],
			["gates", 140, [["+", 30, {"shoot": 0.6}], ["x", 2]], {"seesaw": true}],
			["enemy", 158, 0, 60],
		]})
	# ---------------- WORLD 3: Frosty Fort ----------------
	L.append({"name": "Cold Math", "world": 2, "length": 170, "s2": 90, "s3": 160,
		"boss": {"hp": 3000, "speed": 1.0, "bite": 8},
		"tips": [[8, "Shoot the red gate - it might be worth it!"]],
		"hint": "Flip red gates with bullets, then add before you multiply.",
		"events": [
			["gates", 18, [["-", 10, {"shoot": 1.2}], ["+", 6]]],
			["gates", 40, [["x", 2], ["+", 14]]],
			["enemy", 56, 0, 18],
			["gates", 74, [["+", 20], ["x", 3]]],
			["gates", 94, [["-", 30, {"shoot": 0.7}], ["/", 2]]],
			["enemy", 112, 0, 2, "chonk"],
			["gates", 130, [["x", 2], ["+", 50]]],
			["enemy", 150, 0, 70],
		]})
	L.append({"name": "Avalanche", "world": 2, "length": 190, "s2": 80, "s3": 140,
		"boss": {"hp": 3200, "speed": 1.0, "bite": 8, "minions": 8, "every": 4.0},
		"tips": [[10, "Rolling snow-spikes! Time your moves."]],
		"hint": "Watch the rollers' rhythm and slip through the gaps.",
		"events": [
			["gates", 15, [["+", 10], ["x", 2]]],
			["roller", 32, -1.8, 1.8, 2.2],
			["gates", 50, [["x", 3, {"w": 2.4}], ["+", 12, {"w": 2.4}]], {"move": 1.4, "freq": 0.5}],
			["roller", 66, -4, -0.6, 0.0],
			["roller", 80, 0.6, 4, 0.0],
			["enemy", 96, 0, 30],
			["gates", 114, [["x", 2], ["gun", 1], ["+", 30]]],
			["roller", 130, -2.0, 2.0, 1.8],
			["enemy", 146, 0, 2, "chonk"],
			["gates", 162, [["x", 2, {"w": 2.6}], ["+", 40, {"w": 2.6}]], {"move": 1.2, "freq": 0.6}],
			["enemy", 178, 0, 80],
		]})
	L.append({"name": "Three Ways", "world": 2, "length": 180, "s2": 100, "s3": 180,
		"boss": {"hp": 3600, "speed": 1.0, "bite": 9},
		"tips": [[8, "Every row has a trap. Find it!"]],
		"hint": "Plan two gates ahead: what comes AFTER this gate?",
		"events": [
			["gates", 15, [["+", 8], ["x", 2], ["-", 2]]],
			["gates", 35, [["x", 3], ["+", 10], ["x", 2]]],
			["enemy", 52, 0, 15],
			["gates", 70, [["/", 2], ["+", 25], ["-", 15]]],
			["gates", 90, [["x", 2], ["x", 3, {"shoot": 0.02}], ["+", 40]]],
			["enemy", 108, -2.4, 1, "chonk", "guard"],
			["enemy", 108, 2.4, 50, "blorb", "guard"],
			["gates", 126, [["+", 50], ["gun", 1], ["x", 2]]],
			["enemy", 146, 0, 90],
			["gates", 162, [["-", 40], ["/", 3], ["-", 60]]],
		]})
	L.append({"name": "Blizzard Rush", "world": 2, "length": 190, "s2": 90, "s3": 160,
		"boss": {"hp": 4000, "speed": 1.05, "bite": 10},
		"tips": [[10, "Huge waves incoming - guns up!"]],
		"hint": "Firepower kills waves before they reach you. Mix in GUN gates.",
		"events": [
			["gates", 14, [["gun", 1], ["+", 15]]],
			["enemy", 30, 0, 20],
			["gates", 46, [["x", 2], ["gun", 1]]],
			["enemy", 62, -1.5, 35],
			["enemy", 74, 1.5, 35],
			["gates", 92, [["+", 30], ["x", 2]]],
			["enemy", 108, 0, 70],
			["gates", 126, [["gun", 1], ["x", 2]]],
			["enemy", 142, -1.5, 60],
			["enemy", 154, 1.5, 60],
			["gates", 170, [["+", 60], ["x", 2]]],
			["enemy", 184, 0, 120],
		]})
	L.append({"name": "Ice Fortress", "world": 2, "length": 200, "s2": 100, "s3": 180,
		"boss": {"hp": 9000, "speed": 1.0, "bite": 10, "minions": 10, "every": 3.5},
		"tips": [[20, "Two fortress paths - which one is worth it?"]],
		"hint": "The chonk path hides a big multiplier...",
		"events": [
			["gates", 15, [["+", 15], ["x", 2]]],
			["wall", 28, 120, 0],
			["enemy", 45, -2, 2, "chonk", "guard"],
			["barrel", 45, 2, 40, ["+", 20]],
			["gates", 62, [["x", 3], ["+", 25]]],
			["enemy", 80, -2, 60, "blorb", "guard"],
			["roller", 80, 0.4, 4],
			["gates", 98, [["+", 20, {"shoot": 0.6}], ["+", 20, {"shoot": 0.6}]], {"seesaw": true}],
			["enemy", 112, -2, 1, "chonk", "guard"],
			["enemy", 112, 2, 80, "blorb", "guard"],
			["enemy", 135, 0, 160],
			["gates", 155, [["x", 2], ["gun", 1]]],
			["enemy", 175, 0, 3, "chonk"],
			["gates", 188, [["+", 60], ["x", 2]]],
		]})
	L.append({"name": "The Last Gate", "world": 2, "length": 220, "s2": 120, "s3": 220,
		"boss": {"hp": 6000, "speed": 1.0, "bite": 12, "minions": 14, "every": 3.0},
		"tips": [[10, "Final exam! Everything you learned."], [200, "Beat the Grumble Emperor!"]],
		"hint": "Shoot gates, plan routes, grab guns - use every trick.",
		"events": [
			["gates", 15, [["-", 6, {"shoot": 1.5}], ["+", 4], ["x", 2]]],
			["roller", 30, -1.5, 1.5, 2.0],
			["gates", 45, [["x", 3, {"w": 2.4}], ["+", 15, {"w": 2.4}]], {"move": 1.3, "freq": 0.5}],
			["enemy", 62, 0, 25],
			["wall", 72, 130, 0],
			["barrel", 85, -2, 50, ["x", 2]],
			["enemy", 85, 2, 2, "chonk", "guard"],
			["gates", 100, [["/", 2], ["x", 3]]],
			["enemy", 116, -2, 60, "blorb", "guard"],
			["roller", 116, 0.5, 4],
			["gates", 140, [["gun", 1], ["+", 40, {"shoot": 0.5}]], {"seesaw": true}],
			["enemy", 158, 0, 100],
			["gates", 176, [["x", 2], ["gun", 1], ["+", 80]]],
			["enemy", 194, 0, 3, "chonk"],
			["enemy", 206, 0, 120],
		]})
	var tune := {}
	if FileAccess.file_exists("res://game/core/tuning.json"):
		tune = JSON.parse_string(FileAccess.get_file_as_string("res://game/core/tuning.json"))
	for i in L.size():
		L[i]["id"] = i + 1
		var t: Dictionary = tune.get(str(i + 1), {})
		for key in t:
			L[i][key] = t[key]
	return L
