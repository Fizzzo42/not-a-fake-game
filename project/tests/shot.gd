extends Node
## Screenshot harness: godot --path project res://tests/shot.tscn -- <outdir> <scenario> [level]
## scenarios: home create map upgrades level lineup

var out := "/workspace/not-a-fake-game/screenshots-share"
var main
var bot_on := false

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	var sc := a[1] if a.size() > 1 else "home"
	var lvl := int(a[2]) if a.size() > 2 else 3
	DirAccess.make_dir_recursive_absolute(out)
	if sc == "lineup":
		await _lineup()
		get_tree().quit()
		return
	if not Game.has_profile():
		Game.set_profile("Captain Pickles", 0, "helmet")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	match sc:
		"home":
			main.ui.show_home(); await _wait(1.2); _shot("home")
		"audit":
			var tag: String = a[3] if a.size() > 3 else "x"
			Game.add_coins(3000)
			main.ui.show_home(); await _wait(2.4); _shot("au_%s_01_hub" % tag)
			main.ui.show_daily_force = true
			main.ui.show_daily(); await _wait(0.8); _shot("au_%s_02_daily" % tag); main.ui._close_overlay()
			main.ui.show_daily_force = false
			main.ui.show_map(6); await _wait(1.2); _shot("au_%s_03_map" % tag)
			main.ui.show_upgrades(true); await _wait(0.9); _shot("au_%s_04_armory" % tag)
			main.ui.show_upgrades(false); await _wait(0.9); _shot("au_%s_05_gym" % tag)
			main.ui.show_create(false); await _wait(1.2); _shot("au_%s_06_wardrobe" % tag)
			main.ui.show_home(); await _wait(0.6)
			main.ui.show_vault(); await _wait(0.9); _shot("au_%s_07_vault" % tag); main.ui._close_overlay()
			main.ui.show_settings(true); await _wait(0.9); _shot("au_%s_08_settings" % tag)
			main.start_level(4); await _wait(0.8); _shot("au_%s_09_hud_start" % tag)
			main._start_running(); bot_on = true; await _wait(5.0); _shot("au_%s_10_hud_run" % tag)
			main.pause_game(); await _wait(0.6); _shot("au_%s_11_pause" % tag); main.resume_game()
			main.sim.d = float(main.level.length) - 3.0; await _wait(3.5); _shot("au_%s_12_boss" % tag)
			main.sim.state = RunSim.WON; main.sim.troops = maxi(main.sim.troops, 40); main._finish(); await _wait(2.6); _shot("au_%s_13_win" % tag)
			main.start_level(4); main._start_running(); await _wait(0.5)
			main.sim.d = float(main.level.length) * 0.9; main.sim.state = RunSim.LOST; main.sim.troops = 0; main._finish(); await _wait(2.0); _shot("au_%s_14_soclose" % tag)
			main.start_level(4); main._start_running(); await _wait(0.5)
			main.sim.d = 10.0; main.sim.state = RunSim.LOST; main.sim.troops = 0; main._finish(); await _wait(2.0); _shot("au_%s_15_lose" % tag)
		"hub":
			main.ui.show_home(); await _wait(2.2); _shot("hub")
			var c = main.world.city
			c.focus = Vector2(-6.5, -2.0); await _wait(1.5); _shot("hub_left")
			c.focus = Vector2(6.5, -5.5); await _wait(1.5); _shot("hub_right")
			c.dragging = true; c.focus = Vector2(-13.0, -1.0); await _wait(0.3); _shot("hub_rubber")
			c.dragging = false; await _wait(0.7); _shot("hub_springback")
			c.tap_building("gym"); await _wait(0.12); _shot("hub_tap_squash"); await _wait(1.0); _shot("hub_gym_screen")
			main.ui.show_map(5); await _wait(1.2); _shot("hub_map_screen")
		"closeup":
			main.ui.show_home(); await _wait(2.0)
			main.ui._clear()
			var c = main.world.city
			var keys := ["hq", "tower", "armory", "gym", "wardrobe", "vault", "settings"] if lvl < 1 or a.size() < 4 else [a[3]]
			for k in keys:
				var p: Vector3 = c.buildings[k].pos
				var yaw: float = c.buildings[k].node.rotation.y
				var fwd := Vector3(sin(yaw), 0, cos(yaw))
				var hgt: float = CityView.HEIGHT[k]
				c.override_cam = [p + fwd * (hgt * 2.3 + 6.0) + Vector3(0, hgt * 1.2 + 2.0, 0) + fwd.cross(Vector3.UP) * 3.0, p + Vector3(0, hgt * 0.42, 0)]
				for kk in c.buildings: c.buildings[kk].label.visible = false; c.buildings[kk].sub.visible = false
				await _wait(0.4); _shot("city_" + k)
		"create":
			main.ui.show_create(true); await _wait(1.5); _shot("create")
		"map":
			main.ui.show_map(1); await _wait(1.0); _shot("map")
		"upgrades":
			Game.add_coins(500)
			main.ui.show_upgrades(false); await _wait(0.8); _shot("upgrades")
			main.ui.show_upgrades(true); await _wait(0.8); _shot("weapons")
		"level":
			main.start_level(lvl)
			await _wait(0.6)
			_shot("L%02d_start" % lvl)
			main._start_running()
			bot_on = true
			var marks := [22.0, 48.0, 75.0, 110.0]
			var mi := 0
			var t := 0.0
			while main.state == "run" and t < 90.0:
				await get_tree().process_frame
				t += get_process_delta_time()
				if mi < marks.size() and main.sim.d >= marks[mi]:
					_shot("L%02d_run_%d" % [lvl, int(marks[mi])]); mi += 1
				var ti: Dictionary = main.sim.target_info
				if ti.get("kind", "") == "group" and float(ti.get("dist", 99)) < 7.0 and not has_meta("combat"):
					set_meta("combat", 1); await _wait(0.15); _shot("L%02d_combat" % lvl)
				if ti.get("kind", "") == "gate" and not has_meta("gshot"):
					set_meta("gshot", 1); await _wait(0.5); _shot("L%02d_gateshoot" % lvl)
				if main.sim.state == RunSim.BOSS and not has_meta("boss"):
					set_meta("boss", 1)
					await _wait(1.6); _shot("L%02d_boss" % lvl)
			print("RESULT state=", main.sim.state, " troops=", main.sim.troops, " fps=", Engine.get_frames_per_second(),
				" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			await _wait(1.2)
			_shot("L%02d_result" % lvl)
	get_tree().quit()

func _process(_dt: float) -> void:
	if bot_on and main and main.sim and main.state == "run":
		var s: RunSim = main.sim
		for r in s.rows:
			if r.passed: continue
			var best := -1e9; var bx := 0.0
			for g in r.gates:
				var v := float(s.gate_result(g, s.troops)) if g.op != "gun" else s.troops * 1.3
				if v > best: best = v; bx = s.gate_x(r, g)
			s.target_x = bx
			break

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout

func _shot(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, n])
	print("saved ", n)

func _lineup() -> void:
	var w := WorldView.new()
	add_child(w)
	w.build({"world": 0, "length": 40}, null)
	w.showcase_count = 0
	w.set_look(Color("4aa3ff"), "helmet", Defs.WEAPONS[0])
	var items := [["soldier", Color("4aa3ff")], ["commander", Color("ff5d8f")], ["blorb", Color("b06bff")], ["blorb_candy", Color("ff7ab8")], ["blorb_snow", Color("8fd3ff")], ["chonk", Color("b06bff")], ["barrel", Color("ff5d5d")], ["boss", Color("ff8a5b")]]
	var x := -3.6
	for it in items:
		var m := MeshInstance3D.new()
		m.mesh = Assets.mesh(it[0])
		m.material_override = Assets.mat("char", it[1])
		var sc := 2.6 if it[0] in ["soldier", "commander", "blorb", "blorb_candy", "blorb_snow"] else (1.0 if it[0] != "boss" else 0.75)
		m.scale = Vector3.ONE * sc
		m.position = Vector3(x, 0, 0)
		m.rotation.y = 0.35 if it[0] in ["soldier", "commander"] else -0.25
		if it[0] in ["soldier", "commander"]: m.rotation.y = PI + 0.35
		w.add_child(m)
		x += 1.45
	var hx := -3.0
	for h in ["helmet", "cap", "beanie", "frog", "bunny", "party", "crown"]:
		var c := MeshInstance3D.new()
		c.mesh = Assets.mesh("commander")
		c.material_override = Assets.mat("char", Color("5fd36a"))
		var hm := MeshInstance3D.new()
		hm.mesh = Assets.mesh("hat_" + h)
		hm.material_override = Assets.mat("char", Color("5fd36a"))
		c.add_child(hm)
		c.scale = Vector3.ONE * 1.9
		c.rotation.y = PI + 0.25
		c.position = Vector3(hx, 0, 2.2)
		w.add_child(c)
		hx += 1.0
	w.set_cam_mode("custom")
	await get_tree().process_frame
	w.cam.look_at_from_position(Vector3(0, 2.4, 9.5), Vector3(0, 0.9, 0.5), Vector3.UP)
	w.set_process(false)
	await _wait(0.5)
	w.cam.look_at_from_position(Vector3(0, 2.4, 9.5), Vector3(0, 0.9, 0.5), Vector3.UP)
	await get_tree().process_frame
	_shot("assets_lineup")
