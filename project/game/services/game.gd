extends Node
## Game services autoload: profile, progression and settings behind a versioned JSON schema.
## All persistence goes through `backend` (SaveBackend) so an online backend can be dropped in later.

signal profile_changed
signal coins_changed

const SCHEMA := 1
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
		"progress": {"coins": 0, "levels": {}, "upgrades": {}, "weapons": ["pea"], "weapon": "pea", "runs": 0, "seen_tips": []},
		"settings": {"music": 0.6, "sfx": 0.8, "quality": -1, "battery": false, "haptics": true, "show_fps": false},
		"sync": {"pending": [], "last_sync": 0, "updated_at": 0},
	}

func _migrate(d: Dictionary) -> Dictionary:
	var def := _default()
	if d.is_empty():
		return def
	# schema upgrades go here: if int(d.get("schema", 0)) < 2: ...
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

func record_result(id: int, won: bool, stars: int, survivors: int, coins_won: int) -> Dictionary:
	var info := level_info(id)
	var first_clear := won and int(info.stars) == 0
	var new_stars: int = maxi(0, stars - int(info.stars))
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
	return {"first_clear": first_clear, "bonus": bonus, "new_best": won and survivors > int(info.best)}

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
