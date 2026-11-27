extends Node
## Game services autoload: profile, progression and settings behind a versioned JSON schema.
## All persistence goes through `backend` (SaveBackend) so an online backend can be dropped in later.

signal profile_changed
signal coins_changed

const SCHEMA := 2
var backend: SaveBackend
var data: Dictionary = {}
var current_level := 1
var is_mobile := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_mobile = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	backend = LocalSaveBackend.new()
	data = _migrate(backend.load_data())
	apply_settings()

func title() -> String:
	return str(ProjectSettings.get_setting("application/config/name", "Game"))

# ---------------- schema ----------------
func _default() -> Dictionary:
	return {
		"schema": SCHEMA,
		"player": {"id": "", "name": "", "color": 0, "hat": "helmet", "created": 0},
		"progress": {"coins": 0, "levels": {}, "upgrades": {}, "weapons": ["pea"], "weapon": "pea", "runs": 0, "seen_tips": [],
			"streak": 0, "best_streak": 0, "chest": 0, "daily_day": -1, "daily_streak": 0},
		"settings": {"music": 0.6, "sfx": 0.8, "quality": -1, "battery": false, "haptics": true, "show_fps": false},
		"sync": {"pending": [], "last_sync": 0, "updated_at": 0},
	}

func _migrate(d: Dictionary) -> Dictionary:
	var def := _default()
	if d.is_empty():
		return def
	# v2: worlds grew from 6 to 10 levels each -> remap saved level ids
	if int(d.get("schema", 1)) < 2 and d.has("progress") and d.progress is Dictionary and d.progress.get("levels") is Dictionary:
		var old: Dictionary = d.progress.levels
		var nl := {}
		for k in old:
			var i := int(k)
			nl[str(i + 4 * int((i - 1) / 6))] = old[k]
		d.progress.levels = nl
	for k in def:
		if not d.has(k) or typeof(d[k]) != typeof(def[k]):
			d[k] = def[k]
		elif d[k] is Dictionary:
			for kk in def[k]:
				if not d[k].has(kk):
					d[k][kk] = def[k][kk]
	d.schema = SCHEMA
	return d

func save() -> void:
	data.sync.updated_at = int(Time.get_unix_time_from_system())
	backend.save_data(data)

# ---------------- profile ----------------
func player() -> Dictionary: return data.player
func progress() -> Dictionary: return data.progress
func settings() -> Dictionary: return data.settings

func has_profile() -> bool:
	return str(data.player.name) != ""

func _uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]

func set_profile(pname: String, color: int, hat: String) -> void:
	if str(data.player.id) == "":
		data.player.id = _uuid()
		data.player.created = int(Time.get_unix_time_from_system())
	data.player.name = pname.strip_edges().substr(0, 16)
	data.player.color = color
	data.player.hat = hat
	save()
	profile_changed.emit()

func squad_color() -> Color:
	return Defs.SQUAD_COLORS[clampi(int(data.player.color), 0, Defs.SQUAD_COLORS.size() - 1)]

# ---------------- progress ----------------
func level_info(id: int) -> Dictionary:
	return data.progress.levels.get(str(id), {"stars": 0, "best": 0})

func total_stars() -> int:
	var s := 0
	for k in data.progress.levels:
		s += int(data.progress.levels[k].get("stars", 0))
	return s

func is_unlocked(id: int) -> bool:
	return id == 1 or int(level_info(id - 1).stars) > 0

func coins() -> int:
	return int(data.progress.coins)

func add_coins(n: int) -> void:
	data.progress.coins = coins() + n
	coins_changed.emit()

## Win streak -> coin multiplier (x1.0 .. x2.0)
func streak_mult() -> float:
	return 1.0 + 0.25 * mini(int(data.progress.streak), 4)

const CHEST_EVERY := 3

func record_result(id: int, won: bool, stars: int, survivors: int, coins_won: int) -> Dictionary:
	var info := level_info(id)
	var first_clear := won and int(info.stars) == 0
	var new_stars: int = maxi(0, stars - int(info.stars))
	var stars_before := total_stars()
	var mult := 1.0
	var chest := {}
	if won:
		data.progress.streak = int(data.progress.streak) + 1
		data.progress.best_streak = maxi(int(data.progress.best_streak), int(data.progress.streak))
		mult = streak_mult()
		coins_won = int(round(coins_won * mult))
		data.progress.chest = int(data.progress.chest) + 1
		if int(data.progress.chest) >= CHEST_EVERY:
			data.progress.chest = 0
			chest = _roll_chest(id)
	else:
		data.progress.streak = 0
	var bonus := (25 + id * 5) if first_clear else 0
	bonus += new_stars * 10
	if won:
		data.progress.levels[str(id)] = {"stars": maxi(int(info.stars), stars), "best": maxi(int(info.best), survivors)}
	data.progress.runs = int(data.progress.runs) + 1
	add_coins(coins_won + bonus)
	# queued for a future leaderboard / cloud sync (bounded)
	var p: Array = data.sync.pending
	p.append({"level": id, "won": won, "stars": stars, "survivors": survivors, "t": int(Time.get_unix_time_from_system())})
	while p.size() > 50:
		p.pop_front()
	save()
	return {"first_clear": first_clear, "bonus": bonus, "new_best": won and survivors > int(info.best), "mult": mult,
		"streak": int(data.progress.streak), "chest": chest, "chest_progress": int(data.progress.chest),
		"stars_before": stars_before, "stars_after": total_stars()}

func _roll_chest(id: int) -> Dictionary:
	var r := randf()
	var c := {"coins": int(round(randf_range(80, 160) + id * 14))}
	if r < 0.35:
		# free upgrade level on the cheapest non-maxed upgrade
		var best: Dictionary = {}
		var best_cost := 1 << 30
		for u in Defs.UPGRADES:
			var l := upgrade_level(u.id)
			if l < int(u.max) and Defs.upgrade_cost(u, l) < best_cost:
				best_cost = Defs.upgrade_cost(u, l); best = u
		if not best.is_empty():
			data.progress.upgrades[best.id] = upgrade_level(best.id) + 1
			c["upgrade"] = best.name
	elif r < 0.5:
		c.coins *= 3
		c["jackpot"] = true
	add_coins(int(c.coins))
	return c

## Daily gift: once per calendar day, grows with consecutive days (max 7).
func _today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

func daily_available() -> bool:
	return int(data.progress.daily_day) != _today() and has_profile() and int(data.progress.runs) > 0

func claim_daily() -> int:
	if not daily_available(): return 0
	var t := _today()
	data.progress.daily_streak = (int(data.progress.daily_streak) + 1) if int(data.progress.daily_day) == t - 1 else 1
	data.progress.daily_day = t
	var n := 100 + 60 * (mini(int(data.progress.daily_streak), 7) - 1) + 10 * total_stars()
	add_coins(n)
	save()
	return n

## Next thing to unlock with stars (weapon or hat) for the progress bar.
func next_unlock() -> Dictionary:
	var ts := total_stars()
	var best := {}
	for w in Defs.WEAPONS:
		if int(w.stars) > ts and (best.is_empty() or int(w.stars) < int(best.stars)):
			best = {"name": w.name, "stars": int(w.stars), "icon": "w_" + w.id}
	for h in Defs.HATS:
		if int(h.stars) > ts and (best.is_empty() or int(h.stars) < int(best.stars)):
			best = {"name": h.name, "stars": int(h.stars), "icon": "crown"}
	return best

func upgrade_level(uid: String) -> int:
	return int(data.progress.upgrades.get(uid, 0))

func buy_upgrade(u: Dictionary) -> bool:
	var lvl := upgrade_level(u.id)
	if lvl >= int(u.max): return false
	var cost := Defs.upgrade_cost(u, lvl)
	if coins() < cost: return false
	add_coins(-cost)
	data.progress.upgrades[u.id] = lvl + 1
	save()
	return true

func owns_weapon(wid: String) -> bool:
	return data.progress.weapons.has(wid)

func buy_weapon(w: Dictionary) -> bool:
	if owns_weapon(w.id) or total_stars() < int(w.stars) or coins() < int(w.cost): return false
	add_coins(-int(w.cost))
	data.progress.weapons.append(w.id)
	data.progress.weapon = w.id
	save()
	return true

func equip_weapon(wid: String) -> void:
	if owns_weapon(wid):
		data.progress.weapon = wid
		save()

func run_stats() -> Dictionary:
	return Defs.stats_for(data.progress)

func tip_seen(key: String) -> bool:
	return data.progress.seen_tips.has(key)

func mark_tip(key: String) -> void:
	if not tip_seen(key):
		data.progress.seen_tips.append(key)

func reset_all() -> void:
	data = _default()
	save()
	apply_settings()
	profile_changed.emit()
	coins_changed.emit()

# ---------------- settings ----------------
func quality() -> int:
	var q := int(data.settings.quality)
	if q < 0:
		q = 1 if is_mobile else 2
	return q

func apply_settings() -> void:
	var s: Dictionary = data.settings
	Sfx.set_volumes(float(s.music), float(s.sfx))
	set_fps_mode(false)
	var vp := get_viewport()
	if vp:
		match quality():
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.7
			1:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 1.0
			_:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 1.0

var _in_run := false
func set_fps_mode(in_run: bool) -> void:
	_in_run = in_run
	# Menus run at 30 fps (they barely move); gameplay at 60, or 30 with battery saver.
	if not in_run or bool(data.settings.battery):
		Engine.max_fps = 30
	else:
		Engine.max_fps = 60

func haptic(ms: int) -> void:
	if bool(data.settings.haptics):
		Input.vibrate_handheld(ms)
