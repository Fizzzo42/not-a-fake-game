extends SceneTree
## Difficulty auto-tuner: for each hand-designed level, finds the enemy/boss scale `k` so that with BASE
## stats (no upgrades) a target share of gate-choice combinations wins (the puzzle stays solvable, wrong
## choices lose), then derives 2/3-star thresholds from the best route. Writes game/core/tuning.json.

const TARGET_WIN := [0.36, 0.26, 0.18]   # per world (v2: harder)
const ONBOARD_WIN := 0.75                 # levels 1-2 stay nearly fail-proof

func _init() -> void:
	var S = load("res://tests/solve.gd")
	S.lib_mode = true
	var solver = S.new()
	var only := []
	for a in OS.get_cmdline_user_args(): only.append(int(a))
	var out := {}
	if FileAccess.file_exists("res://game/core/tuning.json"):
		out = JSON.parse_string(FileAccess.get_file_as_string("res://game/core/tuning.json"))
	for lv0 in Levels.all():
		if not only.is_empty() and not only.has(int(lv0.id)): continue
		var best_k := 0.2
		var best_score := 1e9
		var best_res := {}
		var k := 0.3
		while k <= 3.4:
			var lv: Dictionary = lv0.duplicate(true)
			lv.k = k
			var r := _eval(solver, lv)
			if r.best > 0:
				var target: float = ONBOARD_WIN if int(lv0.id) <= 2 else TARGET_WIN[int(lv.world)] - 0.06 * float((int(lv0.id) - 1) % 10) / 9.0
				var score := absf(r.win - target) + (0.0 if r.greedy_ok else 0.05)
				if score < best_score:
					best_score = score; best_k = k; best_res = r
			k += 0.1
		var b: int = best_res.get("best", 1)
		var s3 := _nice(b * 0.85)
		var s2 := _nice(b * 0.5)
		out[str(lv0.id)] = {"k": snappedf(best_k, 0.01), "s2": s2, "s3": s3}
		print("L%02d %-18s k=%.2f win=%.0f%% best=%d greedy=%d med=%d -> s2=%d s3=%d" % [lv0.id, lv0.name, best_k, best_res.get("win", 0) * 100, b, best_res.get("greedy", 0), best_res.get("med", 0), s2, s3])
	var f := FileAccess.open("res://game/core/tuning.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	quit()

func _nice(v: float) -> int:
	if v < 30: return maxi(2, int(round(v)))
	if v < 100: return int(round(v / 5.0)) * 5
	return int(round(v / 10.0)) * 10

func _eval(solver, lv: Dictionary) -> Dictionary:
	var sizes: Array = solver._choice_rows(lv)
	var total := 1
	for n in sizes: total *= n
	var wins := 0
	var best := 0
	var res := []
	for c in total:
		var combo := []
		var kk := c
		for n in sizes:
			combo.append(kk % n); kk /= n
		var s: RunSim = solver.run_policy(lv, Defs.base_stats(), combo)
		var t := s.troops if s.state == RunSim.WON else 0
		if s.state == RunSim.WON: wins += 1
		best = maxi(best, t)
		res.append(t)
	res.sort()
	var g: RunSim = solver.run_policy(lv, Defs.base_stats(), [], true)
	var gt := g.troops if g.state == RunSim.WON else 0
	return {"win": float(wins) / total, "best": best, "greedy": gt, "greedy_ok": gt < best, "med": res[res.size() / 2]}
