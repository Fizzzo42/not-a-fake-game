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
		"boss": {"hp": 300, "speed": 1.0, "bite": 3},
		"tips": [[5, "Add first, multiply later!"]],
		"hint": "Adding before multiplying gives way more troops.",
		"events": [
			["gates", 15, [["+", 10], ["x", 2]]],
			["gates", 38, [["x", 3], ["+", 10]]],
			["enemy", 60, 0, 22],
			["gates", 80, [["+", 6], ["x", 2]]],
			["enemy", 100, -2, 18, "blorb", "guard"],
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
		"boss": {"hp": 1100, "speed": 1.15, "bite": 4},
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
		"tips": [[10, "Dodge the spike rollers!"], [28, "These gates move - time it!"]],
		"hint": "Rollers only hit the part of your squad they touch.",
		"events": [
			["roller", 20, -4, -0.4],
			["gates", 38, [["x", 2, {"w": 2.6}], ["+", 5, {"w": 2.6}]], {"move": 1.2, "freq": 0.5}],
			["roller", 52, 0.4, 4],
			["enemy", 68, 0, 20],
			["gates", 86, [["+", 10], ["x", 3], ["-", 8]]],
			["roller", 102, -1.6, 1.6, 2.0],
			["enemy", 122, -2, 20, "blorb", "guard"],
			["barrel", 122, 2, 30, ["x", 2]],
			["gates", 148, [["+", 15], ["x", 2]]],
			["enemy", 165, 0, 35],
		]})
	for i in L.size():
		L[i]["id"] = i + 1
	return L
