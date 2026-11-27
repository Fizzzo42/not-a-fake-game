extends Node3D
## Orchestrates menus <-> runs: input -> RunSim, sim events -> world FX / audio / UI.

var world: WorldView
var ui: GameUI
var sim: RunSim
var level: Dictionary = {}
var state := "menu"          # menu | run | paused | result
var started := false
var dragging := false
var drag_x0 := 0.0
var drag_t0 := 0.0
var key_dir := 0.0
var end_t := -1.0
var slowmo_t := 0.0
var tips_shown := {}
var display_troops := 0
var _menu_world := -1
var _js_t := 0.0
var _autotest := false
var combo := 0
var hitstop_t := 0.0

func _ready() -> void:
	world = WorldView.new()
	add_child(world)
	ui = GameUI.new(self)
	add_child(ui)
	refresh_look()
	go_menu(true)
	if Game.has_profile():
		ui.show_home()
	else:
		# zero-click start: random commander (editable later), straight into level 1
		var nm: String = GameUI.NAMES_A[randi() % GameUI.NAMES_A.size()] + " " + GameUI.NAMES_B[randi() % GameUI.NAMES_B.size()]
		Game.set_profile(nm, randi() % Defs.SQUAD_COLORS.size(), "helmet")
		refresh_look()
		start_level(1)
	# Automated browser test hook: ?autotest=<level> starts that level with a simple steering bot.
	if OS.has_feature("web"):
		var q := str(JavaScriptBridge.eval("location.search", true))
		if q.contains("autotest="):
			var lv := int(q.get_slice("autotest=", 1).get_slice("&", 0))
			if not Game.has_profile():
				Game.set_profile("Test Pilot", 2, "cap")
				refresh_look()
			_autotest = true
			start_level(clampi(lv, 1, Levels.count()))
			_start_running()

# ---------------- menus
func refresh_look() -> void:
	world.set_look(Game.squad_color(), str(Game.player().hat), Defs.weapon(str(Game.progress().weapon)))

func preview_look(col: Color, hat: String) -> void:
	world.set_look(col, hat, Defs.weapon(str(Game.progress().weapon)))

func set_cam(m: String) -> void:
	world.set_cam_mode(m)

func go_menu(force := false) -> void:
	Engine.time_scale = 1.0
	if force or state != "menu" or world.city == null:
		sim = null
		world.build({"city": true}, null)
		world.city.building_tapped.connect(ui.on_building)
	state = "menu"
	world.set_cam_mode("city")
	Sfx.music("music_menu")
	Game.set_fps_mode(false)

func _menu_level() -> int:
	for i in range(1, Levels.count() + 1):
		if int(Game.level_info(i).stars) == 0:
			return i
	return Levels.count()

# ---------------- run
func start_level(id: int) -> void:
	Engine.time_scale = 1.0
	Game.current_level = id
	level = Levels.get_level(id)
	sim = RunSim.new()
	sim.setup(level, Game.run_stats())
	world.build(level, sim)
	refresh_look()
	world.set_cam_mode("run")
	display_troops = sim.troops
	started = false
	dragging = false
	end_t = -1.0
	tips_shown.clear()
	state = "run"
	ui.show_hud(level)
	combo = 0
	Sfx.music("music_" + str(Defs.WORLDS[int(level.world)].palette))
	Game.set_fps_mode(true)
	world.fx.reset_time()

func pause_game() -> void:
	if state != "run": return
	state = "paused"
	get_tree().paused = false
	ui.show_pause()

func resume_game() -> void:
	ui._close_overlay()
	state = "run"
	Game.set_fps_mode(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if state == "run" and started and end_t < 0.0:
			pause_game()

func _unhandled_input(e: InputEvent) -> void:
	if state == "menu" and world.city and ui.home_active:
		if world.city.handle_input(e):
			get_viewport().set_input_as_handled()
		return
	if state != "run":
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			dragging = true
			drag_x0 = e.position.x
			drag_t0 = sim.target_x
			_start_running()
		else:
			dragging = false
	elif e is InputEventScreenTouch and e.index == 0:
		if e.pressed:
			dragging = true
			drag_x0 = e.position.x
			drag_t0 = sim.target_x
			_start_running()
		else:
			dragging = false
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and dragging:
		var w := get_viewport().get_visible_rect().size.x
		var sens := 11.0 if w < get_viewport().get_visible_rect().size.y else 9.0
		var base := minf(w, 900.0)
		sim.target_x = clampf(drag_t0 + (e.position.x - drag_x0) / base * sens, -RunSim.HALF_TRACK, RunSim.HALF_TRACK)
		if absf(sim.target_x) >= RunSim.HALF_TRACK - 0.01:
			drag_x0 = e.position.x
			drag_t0 = sim.target_x
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE, KEY_P]:
			pause_game()
		elif e.keycode in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_W, KEY_UP]:
			_start_running()

func _start_running() -> void:
	if not started:
		started = true
		ui.hide_drag_hint()
		Sfx.play("whoosh")
		Sfx.play("go", 1.0, -4.0)
		world.kick_fov(5.0)

func _process(dt: float) -> void:
	var real_dt := dt / maxf(Engine.time_scale, 0.01)
	if hitstop_t > 0.0:
		hitstop_t -= real_dt
		if hitstop_t <= 0.0 and slowmo_t <= 0.0:
			Engine.time_scale = 1.0
	if slowmo_t > 0.0:
		slowmo_t -= real_dt
		if slowmo_t <= 0.0:
			Engine.time_scale = 1.0
	if state == "run" and sim:
		key_dir = Input.get_axis("ui_left", "ui_right")
		if Input.is_key_pressed(KEY_A): key_dir = -1.0
		if Input.is_key_pressed(KEY_D): key_dir = 1.0
		if key_dir != 0.0:
			_start_running()
			sim.target_x = clampf(sim.target_x + key_dir * 9.0 * dt, -RunSim.HALF_TRACK, RunSim.HALF_TRACK)
		if _autotest:
			for r in sim.rows:
				if r.passed: continue
				var best := -1e9
				for g in r.gates:
					var v := float(sim.gate_result(g, sim.troops)) if g.op != "gun" else sim.troops * 1.3
					if v > best:
						best = v
						sim.target_x = sim.gate_x(r, g)
				break
		if started:
			# fixed-size substeps so slow devices keep correct game speed (capped to avoid spiral)
			var left := minf(dt, 0.4 if _autotest else 0.15)
			while left > 0.0001 and state == "run":
				var step := minf(left, 0.05)
				left -= step
				sim.tick(step)
				_handle_events()
			_check_tips()
		if end_t >= 0.0:
			end_t -= real_dt
			if end_t < 0.0:
				_finish()
	world.started_view = started and state == "run"
	if sim and state != "menu":
		display_troops = sim.troops
		world.update_view(dt, display_troops)
		ui.update_hud(dt, sim)
		if sim.boss.get("active", false):
			ui.boss_bar(sim.boss.alive, maxf(0.0, sim.boss.hp / sim.boss.max))
			if sim.boss.alive and sim.boss.get("hit_t", 0.0) > 0.0:
				Sfx.play("boss_hit", randf_range(0.9, 1.1))
	else:
		world.update_view(dt, world.showcase_count)
	_js_state(real_dt)

func hitstop(t: float) -> void:
	if slowmo_t > 0.0: return
	hitstop_t = t
	Engine.time_scale = 0.06

func _check_tips() -> void:
	if int(Game.level_info(level.id).stars) >= 2:
		return
	for i in level.get("tips", []).size():
		var t: Array = level.tips[i]
		if not tips_shown.has(i) and sim.d >= float(t[0]):
			tips_shown[i] = true
			ui.show_tip(t[1])

func _handle_events() -> void:
	for e in sim.events:
		match e[0]:
			"gate":
				var ri: int = e[1]; var gi: int = e[2]
				var r: Dictionary = sim.rows[ri]
				var g: Dictionary = r.gates[gi]
				var col := world._gate_col(e[5])
				var center := Vector3(sim.gate_x(r, g), 0, -r.d)
				world.fx.gate_burst(center, g.w, col)
				var diff: int = e[4] - e[3]
				var txt := sim.gate_label(g) + "!"
				world.fx.number(Vector3(sim.x, 2.6, -sim.d - 1.0), txt, col.lightened(0.3), true)
				if e[5] == 2 or diff >= 0:
					combo += 1
					var pitch := 1.0 + 0.07 * minf(float(combo - 1), 8.0)
					Sfx.play("gate_power" if e[5] == 2 else "gate_good", pitch)
					world.flash = 1.0 if e[5] == 2 else 0.8
					world.kick_fov(4.0 + minf(float(diff) / 15.0, 6.0))
					world.punch_squad(1.0)
					world.fx.sparkle_ring(Vector3(sim.x, 0, -sim.d + 1.0), Color("ffb02e") if e[5] == 2 else col.lightened(0.2), 1.2 + minf(float(diff) / 40.0, 1.2))
					if combo >= 2:
						world.fx.number(Vector3(sim.x + 1.6, 3.4, -sim.d - 1.5), "COMBO x%d" % combo, Color("ff7ab8"), true)
						Sfx.play("combo", 0.9 + 0.08 * minf(float(combo), 6.0), -3.0)
					if diff >= 40:
						world.add_shake(0.22)
						hitstop(0.05)
				else:
					combo = 0
					Sfx.play("gate_bad")
					world.add_shake(0.35)
					world.kick_fov(-4.0)
				Game.haptic(20)
			"gate_tick":
				Sfx.play("gate_tick", 1.0 + randf() * 0.2)
			"kill":
				pass
			"group_dead":
				var g: Dictionary = sim.groups[e[1]]
				if g.kind == "chonk":
					var c := world.group_center(e[1])
					world.fx.explosion(c + Vector3(0, 0.6, 0), 1.0, Color(world.wdef.enemy))
					world.fx.coins(c + Vector3(0, 0.8, 0), 5)
					Sfx.play("explode")
					Sfx.play("coin", 1.2)
					world.add_shake(0.4)
					hitstop(0.07)
				else:
					Sfx.play("pop", 0.8, 2.0)
					world.add_shake(0.12)
			"contact":
				var loss: int = e[2]
				var c := Vector3(sim.x, 0, -sim.d)
				for k in mini(loss, 10):
					world.fx.enemy_pop(c + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-0.5, 0.5)), Color(world.wdef.enemy))
				if loss > 0:
					world.fx.number(Vector3(sim.x, 2.2, -sim.d), "-%d" % loss, Color("ff6b7a"))
					Sfx.play("lose_troop")
					world.add_shake(0.35)
					Game.haptic(40)
			"barrel_break":
				var b: Dictionary = sim.barrels[e[1]]
				var p := Vector3(b.x, 0.6, -b.d)
				world.kill_barrel(e[1])
				world.fx.explosion(p, 0.9, Color("ffb02e") if b.op == "gun" else Color(1.0, 0.55, 0.3))
				world.fx.coins(p, 10)
				if not world.cam.is_position_behind(p):
					ui.fly_coins(world.cam.unproject_position(p), ui.hud_coin_chip, 6, 0)
				hitstop(0.05)
				world.kick_fov(3.0)
				Sfx.play("explode")
				Sfx.play("coin")
				world.add_shake(0.25)
				var t := "+%d" % (e[3] - e[2]) if b.op in ["+", "x"] else ("GUN UP!" if b.op == "gun" else "+%d coins" % int(b.v))
				world.fx.number(p + Vector3(0, 1.8, 0), t, Color("fff27a"), true)
				if b.op == "gun":
					world.flash = 1.0
					Sfx.play("gate_power")
			"barrel_crash":
				var b: Dictionary = sim.barrels[e[1]]
				world.kill_barrel(e[1])
				world.fx.explosion(Vector3(b.x, 0.5, -b.d), 1.0)
				world.fx.number(Vector3(sim.x, 2.2, -sim.d), "-%d" % e[2], Color("ff6b7a"))
				Sfx.play("explode")
				world.add_shake(0.5)
				Game.haptic(60)
			"roller":
				if e[2] > 0:
					world.fx.number(Vector3(sim.x, 2.2, -sim.d), "-%d" % e[2], Color("ff6b7a"))
					Sfx.play("lose_troop")
					world.add_shake(0.3)
					Game.haptic(40)
			"boss_start":
				Sfx.music("music_boss")
				Sfx.play("boss_roar")
				world.set_cam_mode("boss")
				world.add_shake(0.4)
				if level.id <= 2:
					ui.show_tip("Defeat the boss before it reaches you!", 2.2)
			"boss_bite":
				Sfx.play("stomp")
				world.add_shake(0.45)
				world.fx.number(Vector3(sim.x, 2.2, -sim.d), "-%d" % e[1], Color("ff6b7a"))
				world.fx.explosion(Vector3(sim.x, 0.2, -sim.d - 0.8), 0.4, Color(1, 0.8, 0.6))
				Game.haptic(50)
			"boss_spawn":
				var g: Dictionary = sim.groups[e[1]]
				world.fx.sparkle_ring(Vector3(g.x, 0, -g.d), Color(world.wdef.enemy), 1.0)
				Sfx.play("pop", 0.7)
			"boss_dead":
				world.boss_die()
				Sfx.play("explode_big")
				Engine.time_scale = 0.25
				slowmo_t = 1.3
				world.kick_fov(-8.0)
				world.add_shake(0.8)
				Game.haptic(120)
			"won":
				end_t = 1.8
				Sfx.play("win")
				world.fx.confetti_rain(Vector3(sim.x, 0, -sim.d - 2.0), 90)
			"lost":
				end_t = 1.2
				Sfx.play("lose")
				world.add_shake(0.5)
	sim.events.clear()

func _finish() -> void:
	Engine.time_scale = 1.0
	var won := sim.state == RunSim.WON
	var stars := sim.stars()
	var coins := sim.coins_earned()
	var res := Game.record_result(level.id, won, stars, sim.troops, coins)
	state = "result"
	Game.set_fps_mode(false)
	ui.show_result(won, sim, level, res, coins)
	if won:
		world.fx.confetti_rain(Vector3(sim.x, 0, -sim.d - 1.0), 60)

# Small state probe for automated browser tests (window.__nafg).
func _js_state(dt: float) -> void:
	if not OS.has_feature("web"):
		return
	_js_t -= dt
	if _js_t > 0.0:
		return
	_js_t = 0.5
	var s := {"state": state, "started": started, "fps": Engine.get_frames_per_second(),
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"troops": sim.troops if sim else 0, "d": sim.d if sim else 0.0, "sim": sim.state if sim else -1,
		"profile": Game.has_profile(), "vs": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"shown": world.shown, "au": [Sfx.music_a.playing, Sfx.music_a.get_playback_position(), AudioServer.get_mix_rate(), AudioServer.get_bus_count(), Sfx.current_music]}
	JavaScriptBridge.eval("window.__nafg = %s;" % JSON.stringify(s), true)
