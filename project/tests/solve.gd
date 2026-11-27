extends SceneTree
## Headless level solver: brute-forces every gate choice per level with the real RunSim and reports
## best / greedy / worst outcomes, so each puzzle is verified solvable and decisions matter.
## usage: godot --headless --path project -s tests/solve.gd [level_id] [profile=base|mid|high]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var only := int(args[0]) if args.size() > 0 else 0
	var prof := args[1] if args.size() > 1 else "base"
	var st := Defs.base_stats()
	if prof == "mid":
		st = Defs.stats_for({"upgrades": {"squad": 4, "power": 5, "rate": 5, "armor": 2}, "weapon": "bubble"})
	elif prof == "high":
		st = Defs.stats_for({"upgrades": {"squad": 10, "power": 12, "rate": 12, "armor": 5, "range": 3}, "weapon": "star"})
	for lv in Levels.all():
		if only and lv.id != only: continue
		_analyze(lv, st)
	quit()

func _choice_rows(lv: Dictionary) -> Array:
	var s := RunSim.new(); s.setup(lv, Defs.base_stats())
	var out := []
	for r in s.rows: out.append(r.gates.size())
	return out

func run_policy(lv: Dictionary, st: Dictionary, combo: Array, greedy := false) -> RunSim:
	var s := RunSim.new(); s.setup(lv, st)
	var dt := 1.0 / 30.0
	var steps := 0
	while s.state != RunSim.WON and s.state != RunSim.LOST and steps < 9000:
		steps += 1
		var tx := 0.0
		for ri in s.rows.size():
			var r: Dictionary = s.rows[ri]
			if r.passed: continue
			var gi: int = combo[ri] if not greedy else _greedy_pick(s, r)
			gi = mini(gi, r.gates.size() - 1)
			tx = s.gate_x(r, r.gates[gi])
			break
		s.target_x = tx
		s.tick(dt)
		s.events.clear()
	return s

func _greedy_pick(s: RunSim, r: Dictionary) -> int:
	var best := -1e9; var bi := 0
	for gi in r.gates.size():
		var g: Dictionary = r.gates[gi]
		var val := float(s.gate_result(g, s.troops)) if g.op != "gun" else float(s.troops) * 1.15
		if val > best: best = val; bi = gi
	return bi

func _analyze(lv: Dictionary, st: Dictionary) -> void:
	var sizes := _choice_rows(lv)
	var total := 1
	for n in sizes: total *= n
	var wins := 0; var best := -1; var worst := 1 << 30; var best_combo := []
	var results := []
	for k in total:
		var combo := []
		var kk := k
		for n in sizes:
			combo.append(kk % n); kk /= n
		var s := run_policy(lv, st, combo)
		var t := s.troops if s.state == RunSim.WON else 0
		results.append(t)
		if s.state == RunSim.WON: wins += 1
		if t > best: best = t; best_combo = combo
		worst = mini(worst, t)
	results.sort()
	var g := run_policy(lv, st, [], true)
	var gt := g.troops if g.state == RunSim.WON else 0
	var med: int = results[results.size() / 2]
	print("L%02d %-20s combos=%4d win%%=%3d best=%5d med=%5d worst=%4d greedy=%5d  s2=%s s3=%s best=%s" % [lv.id, lv.name, total, 100 * wins / total, best, med, worst, gt, str(lv.get("s2", "-")), str(lv.get("s3", "-")), str(best_combo)])
