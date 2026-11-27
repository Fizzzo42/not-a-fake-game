extends SceneTree
## Headless level solver: brute-forces every gate choice per level with the real RunSim and reports
## best / greedy / worst outcomes, so each puzzle is verified solvable and decisions matter.
## usage: godot --headless --path project -s tests/solve.gd [level_id] [profile=base|mid|high]

static var lib_mode := false

func _init() -> void:
	if lib_mode:
		return
	var args := OS.get_cmdline_user_args()
	var only := int(args[0]) if args.size() > 0 else 0
	var prof := args[1] if args.size() > 1 else "base"
	var st := Defs.base_stats()
	if prof == "mid":
		st = Defs.stats_for({"upgrades": {"squad": 4, "power": 5, "rate": 5, "armor": 2}, "weapon": "bubble"})
	elif prof == "high":
		st = Defs.stats_for({"upgrades": {"squad": 10, "power": 12, "rate": 12, "armor": 5, "range": 3}, "weapon": "star"})
	if args.size() > 3 and args[2] == "trace":
		trace = true
		var combo := []
		for c in args[3].split(","): combo.append(int(c))
		run_policy(Levels.get_level(only), st, combo)
		quit()
		return
	for lv in Levels.all():
		if only and lv.id != only: continue
		_analyze(lv, st)
	quit()

func _choice_rows(lv: Dictionary) -> Array:
	var s := RunSim.new(); s.setup(lv, Defs.base_stats())
	var out := []
	for r in s.rows: out.append(r.gates.size())
	for b in s.barrels: out.append(2)   # barrel-aware: 0 = steer around, 1 = line up and shoot it
	return out

var trace := false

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
		# barrels: either line up behind (choice 1) to blast it, or keep clear; never crash on purpose
		var next_row_d := 1e9
		for r in s.rows:
			if not r.passed: next_row_d = r.d; break
		var nr := s.rows.size()
		for bi in s.barrels.size():
			var b: Dictionary = s.barrels[bi]
			if not b.alive: continue
			var brel: float = b.d - s.d
			if brel < 0.0 or brel > 22.0: continue
			var aim := true if greedy else (combo.size() > nr + bi and int(combo[nr + bi]) == 1)
			if aim and brel > 2.2 and b.d < next_row_d + 1.0:
				tx = b.x
			elif brel < 4.0 and absf(tx - b.x) < 1.6:
				tx = b.x + (1.8 if b.x < 0.0 else -1.8)
			break
		# dodge upcoming rollers like a player would
		for h in s.hazards:
			if h.passed: continue
			var rel: float = h.d - s.d
			if rel < 0.0 or rel > 14.0: continue
			var a0: float = h.x0 + h.off - 0.4
			var a1: float = h.x1 + h.off + 0.4
			if tx > a0 and tx < a1:
				var left := a0 - 0.6
				var right := a1 + 0.6
				var lok := left > -RunSim.HALF_TRACK + 0.3
				var rok := right < RunSim.HALF_TRACK - 0.3
				if lok and (not rok or absf(tx - left) < absf(tx - right)): tx = left
				elif rok: tx = right
			break
		s.target_x = tx
		s.tick(dt)
		if trace:
			for e in s.events:
				if e[0] in ["gate", "contact", "barrel_break", "barrel_crash", "roller", "boss_start", "won", "lost", "dodged"]:
					print("  d=%.0f t=%.1f troops=%d gun=%d %s" % [s.d, s.time, s.troops, s.gun_tier, str(e)])
		s.events.clear()
	if trace:
		print("  END state=%d troops=%d boss_hp=%.0f time=%.1f" % [s.state, s.troops, s.boss.hp, s.time])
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
