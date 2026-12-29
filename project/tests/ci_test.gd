extends SceneTree
## Regression tests. Run: npm run test:godot
var fails := 0
var checks := 0

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)

func frames(n := 5) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	create_timer(240.0, true, false, true).timeout.connect(func(): print("FAIL timeout"); quit(1))
	await run()
	print("CI TESTS: %d checks, %d failures" % [checks, fails])
	quit(1 if fails or checks == 0 else 0)

func wait(t := 0.15) -> void:
	await create_timer(t, true, false, true).timeout

func run() -> void:
	var G = root.get_node("Game")
	G.reset_all()
	# gates and spring
	var s := RunSim.new(); s.setup(Levels.get_level(1), Defs.base_stats())
	check(s.gate_result({"op": "+", "v": 5.0}, 10) == 15, "add gate")
	check(s.gate_result({"op": "x", "v": 3.0}, 10) == 30, "mul gate")
	check(s.gate_result({"op": "/", "v": 2.0}, 9) == 5, "div gate")
	var sp := Spring.new(0.0); sp.target = 1.0
	for i in 600: sp.update(1.0 / 60.0)
	check(sp.settled(0.01), "spring settles")

	# every level is playable and winnable
	var S = load("res://tests/solve.gd")
	S.lib_mode = true
	var solver = S.new()
	check(Levels.count() >= 30, "at least 30 levels")
	var strong := Defs.stats_for({"upgrades": {"squad": 15, "power": 20, "rate": 20, "armor": 10, "range": 6}, "weapon": "rainbow"})
	var base_wins := 0
	for lv in Levels.all():
		var r: RunSim = solver.run_policy(lv, Defs.base_stats(), [], true)
		check(r.state == RunSim.WON or r.state == RunSim.LOST, "level %d finishes" % lv.id)
		if r.state == RunSim.WON: base_wins += 1
		if lv.id <= 2: check(r.state == RunSim.WON, "onboarding level %d winnable" % lv.id)
		var r2: RunSim = solver.run_policy(lv, strong, [], true)
		check(r2.state == RunSim.WON and r2.stars() >= 1 and r2.coins_earned() > 0, "level %d winnable" % lv.id)
	check(base_wins >= 20, "most levels beatable without upgrades (%d)" % base_wins)
	solver.free()

	# progression
	check(not G.has_profile() and not G.daily_available(), "fresh profile")
	G.set_profile("  Tester  ", 1, "cap")
	check(G.player().name == "Tester" and G.player().id.length() == 36, "profile")
	check(not G.buy_upgrade(Defs.UPGRADES[0]), "cannot afford upgrade")
	check(not G.is_unlocked(2), "level 2 locked")
	var res: Dictionary = G.record_result(1, true, 3, 20, 100)
	check(res.first_clear and G.coins() == 125 + 30 + 30 and G.is_unlocked(2), "first clear rewards")
	G.record_result(2, true, 3, 20, 10)
	res = G.record_result(3, true, 2, 20, 10)
	check(not res.chest.is_empty(), "chest every 3 wins")
	G.record_result(4, false, 0, 0, 0)
	check(G.progress().streak == 0 and G.progress().best_streak == 3, "loss resets streak")
	check(G.claim_daily() > 0 and G.claim_daily() == 0, "daily once")
	G.add_coins(100000)
	for u in Defs.UPGRADES:
		var before: int = G.upgrade_level(u.id)
		check(G.buy_upgrade(u) and G.upgrade_level(u.id) == before + 1, "upgrade " + u.id)
	check(G.buy_weapon(Defs.weapon("bubble")) and not G.buy_weapon(Defs.weapon("rainbow")), "weapons gated by stars")
	G.equip_weapon("pea")
	check(G.progress().weapon == "pea", "equip")
	check(not G.next_unlock().is_empty(), "next unlock")
	G.mark_tip("t"); check(G.tip_seen("t"), "tip")
	G.save()
	var back: Dictionary = G._migrate(G.backend.load_data())
	check(int(back.progress.coins) == G.coins(), "save roundtrip")
	var mig: Dictionary = G._migrate({"schema": 1, "progress": {"levels": {"7": {"stars": 1}}}})
	check(mig.progress.levels.has("11") and mig.progress.has("coins"), "v1 migration")

	# scene flow
	G.reset_all()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await wait(0.3)
	check(main.state == "run" and G.has_profile(), "fresh start in level 1")
	main._start_running(); await wait(0.5)
	check(main.sim.d > 0, "run advances")
	main.pause_game(); await wait()
	check(main.state == "paused", "paused")
	main.resume_game()
	main.sim.state = RunSim.WON; main._finish(); await wait(0.3)
	check(main.state == "result" and G.is_unlocked(2), "win recorded")
	main.go_menu(true)
	main.ui.show_home(); await wait()
	main.ui.show_daily(); await wait(); main.ui._close_overlay()
	main.ui.show_vault(); await wait(); main.ui._close_overlay()
	main.ui.show_map(1); await wait()
	main.ui.show_level_popup(1); await wait(); main.ui._close_overlay()
	main.ui.show_upgrades(true); await wait()
	main.ui.show_upgrades(false); await wait()
	main.ui.show_create(false); await wait()
	main.ui.show_home(); await wait()
	main.ui.show_settings(true); await wait(); main.ui._close_overlay()
	for id in [11, 21]:
		main.start_level(id); main._start_running(); await wait(0.4)
		check(main.state == "run", "world level %d starts" % id)
	main.sim.state = RunSim.LOST; main.sim.troops = 0; main._finish(); await wait(0.3)
	check(main.state == "result", "loss shown")
	main.queue_free(); await frames(3)
