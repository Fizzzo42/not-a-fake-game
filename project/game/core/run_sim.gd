class_name RunSim
extends RefCounted
## Pure gameplay simulation of one level run (no nodes, no rendering). The view reads its state and the
## `events` list; the headless solver (tests/solve.gd) runs the very same code to verify every level.
## Distances: `d` grows along the track (world z = -d). x is lateral, track spans [-HALF_TRACK, HALF_TRACK].

const SPEED := 7.0            # squad forward speed (m/s)
const HALF_TRACK := 4.0
const STEER_SPEED := 11.0     # max lateral speed (m/s)
const BASE_RANGE := 14.0
const BASE_DPS := 1.5         # damage per soldier per second
const SPACING := 0.33         # formation spacing (must match the view)
const MAX_SHOWN := 100
const ACTIVATE_DIST := 24.0   # rushing enemies start running when this close
const RUSH_SPEED := 3.5
const BOSS_START_GAP := 16.0

enum { RUN, BOSS, WON, LOST }

var lv: Dictionary
var stats: Dictionary
var state := RUN
var d := 0.0
var x := 0.0
var target_x := 0.0
var troops := 0
var peak := 0
var gun_tier := 0
var time := 0.0
var length := 200.0
var kills := 0
var bonus_coins := 0
var rows: Array = []
var groups: Array = []
var barrels: Array = []
var hazards: Array = []
var walls: Array = []
var boss: Dictionary = {}
var events: Array = []
var shot_acc := 0.0
var target_info := {}         # what we are shooting at this frame (for the view)
var _rng := 1
var _wall_side := {}

static func half_width(n: int) -> float:
	return SPACING * sqrt(float(mini(maxi(n, 1), MAX_SHOWN))) + 0.25

func setup(level: Dictionary, st: Dictionary) -> void:
	lv = level
	stats = st
	length = float(level.get("length", 200))
	troops = int(st.get("start", 5)) + int(level.get("bonus_start", 0))
	peak = troops
	_rng = int(level.get("id", 1)) * 7919 + 13
	var k := float(level.get("k", 1.0))   # difficulty scale from tests/tune.gd
	for e in level.get("events", []):
		var t: String = e[0]
		match t:
			"gates": rows.append(_make_row(e))
			"enemy":
				var kind: String = e[4] if e.size() > 4 else "blorb"
				var n := int(e[3]) if kind == "chonk" else maxi(1, int(round(float(e[3]) * k)))
				groups.append(_make_group(e[1], e[2], n, kind, e[5] if e.size() > 5 else "rush"))
			"barrel": barrels.append({"d": float(e[1]), "x": float(e[2]), "hp": float(e[3]), "max": float(e[3]),
				"op": e[4][0], "v": float(e[4][1]), "alive": true, "hit_t": 0.0})
			"roller": hazards.append({"d": float(e[1]), "x0": float(e[2]), "x1": float(e[3]), "move": float(e[4]) if e.size() > 4 else 0.0, "passed": false, "off": 0.0})
			"wall": walls.append({"d0": float(e[1]), "d1": float(e[2]), "x": float(e[3])})
	rows.sort_custom(func(a, b): return a.d < b.d)
	var b: Dictionary = level.get("boss", {})
	var bhp := float(b.get("hp", 300)) * k
	boss = {"d": length + BOSS_START_GAP, "hp": bhp, "max": bhp, "speed": float(b.get("speed", 1.0)),
		"bite": int(b.get("bite", 3)), "minions": int(b.get("minions", 0)), "every": float(b.get("every", 4.0)),
		"alive": true, "active": false, "bite_t": 0.0, "spawn_t": 2.5, "hit_t": 0.0}

func _make_row(e: Array) -> Dictionary:
	var spec: Array = e[2]
	var opts: Dictionary = e[3] if e.size() > 3 else {}
	var n := spec.size()
	var gates := []
	for i in n:
		var g: Array = spec[i]
		var extra: Dictionary = g[2] if g.size() > 2 else {}
		var w: float = extra.get("w", 2.0 * HALF_TRACK / n)
		var cx: float = extra.get("x", -HALF_TRACK + (i + 0.5) * 2.0 * HALF_TRACK / n)
		var op: String = g[0]
		var v := float(g[1])
		if op == "-":
			op = "+"; v = -v
		gates.append({"op": op, "v": v, "cx": cx, "w": w, "shoot": float(extra.get("shoot", 0.0)), "used": false})
	return {"d": float(e[1]), "gates": gates, "passed": false, "chosen": -1, "move": float(opts.get("move", 0.0)),
		"freq": float(opts.get("freq", 0.8)), "seesaw": bool(opts.get("seesaw", false)), "off": 0.0}

func _make_group(dd, xx, n, kind: String, mode: String) -> Dictionary:
	var uhp := 1.0 if kind == "blorb" else 40.0
	return {"d": float(dd), "x": float(xx), "n": int(n), "kind": kind, "uhp": uhp, "hp": float(n) * uhp, "mode": mode,
		"active": mode == "rush" and false, "alive": true, "hit_t": 0.0}

func _rand() -> float:
	_rng = (_rng * 1103515245 + 12345) & 0x7fffffff
	return float(_rng) / float(0x7fffffff)

func gate_x(row: Dictionary, g: Dictionary) -> float:
	return g.cx + row.off

func group_radius(g: Dictionary) -> float:
	if g.kind == "chonk":
		return 0.55
	return 0.4 * sqrt(float(mini(g.n, 60))) + 0.25

func dps() -> float:
	return float(troops) * BASE_DPS * float(stats.get("dmg", 1.0)) * float(stats.get("rate", 1.0)) * (1.0 + 0.5 * gun_tier)

func gate_result(g: Dictionary, n: int) -> int:
	var v := int(floor(g.v)) if g.v >= 0 else -int(floor(-g.v))
	match g.op:
		"+": return n + v
		"x": return n * maxi(int(floor(g.v)), 0)
		"/": return int(ceil(float(n) / maxf(1.0, floor(g.v))))
		_: return n

func gate_label(g: Dictionary) -> String:
	match g.op:
		"+":
			var v := int(floor(g.v)) if g.v >= 0 else -int(floor(-g.v))
			return ("+%d" % v) if v >= 0 else ("%d" % v)
		"x": return "x%d" % int(floor(g.v))
		"/": return "÷%d" % int(floor(g.v))
		"gun": return "GUN +%d" % int(g.v)
	return "?"

func gate_good(g: Dictionary) -> int:
	# 1 good (blue), -1 bad (red), 2 power (gold)
	match g.op:
		"+": return 1 if g.v >= 0 else -1
		"x": return 1 if g.v >= 1 else -1
		"/": return -1
		"gun": return 2
	return 0

func _loss(n: int) -> int:
	return int(round(float(n) * (1.0 - float(stats.get("armor", 0.0)))))

func _set_troops(n: int, why: String) -> void:
	var before := troops
	troops = maxi(n, 0)
	peak = maxi(peak, troops)
	if troops != before:
		events.append(["troops", before, troops, why])

func tick(dt: float) -> void:
	if state == WON or state == LOST:
		return
	time += dt
	# --- movement
	if state == RUN:
		d += SPEED * dt
	var tx := clampf(target_x, -HALF_TRACK + 0.3, HALF_TRACK - 0.3)
	x = move_toward(x, tx, STEER_SPEED * dt)
	for wi in walls.size():
		var w: Dictionary = walls[wi]
		if d >= w.d0 - 0.5 and d <= w.d1:
			if not _wall_side.has(wi):
				_wall_side[wi] = -1.0 if x < w.x else 1.0
			if _wall_side[wi] < 0.0:
				x = minf(x, w.x - 0.45)
			else:
				x = maxf(x, w.x + 0.45)
	x = clampf(x, -HALF_TRACK + 0.3, HALF_TRACK - 0.3)
	var hw := half_width(troops)
	# --- moving rows / rollers
	for r in rows:
		if r.move != 0.0 and not r.passed:
			r.off = r.move * sin(time * r.freq * TAU)
	for h in hazards:
		if h.move != 0.0 and not h.passed:
			h.off = h.move * sin(time * 0.7 * TAU)
	# --- enemies
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		if not g.alive:
			continue
		var rel: float = g.d - d
		if g.mode == "rush" and rel < ACTIVATE_DIST:
			g.active = true
		if g.active:
			g.d -= RUSH_SPEED * dt
			g.x = move_toward(g.x, x, 1.3 * dt)
		rel = g.d - d
		var overlap := absf(g.x - x) < hw + group_radius(g) * 0.7
		if rel <= 0.25 and overlap:
			var loss: int
			if g.kind == "chonk":
				loss = _loss(int(ceil(g.hp / 4.0)))
			else:
				loss = _loss(g.n)
			g.alive = false
			events.append(["contact", gi, loss])
			_set_troops(troops - loss, "contact")
		elif rel < -1.5:
			g.alive = false
			events.append(["dodged", gi])
	# --- barrels crash
	for bi in barrels.size():
		var b: Dictionary = barrels[bi]
		if b.alive and d >= b.d - 0.3:
			b.alive = false
			if absf(b.x - x) < hw + 0.3:
				var loss := _loss(int(ceil(b.hp * 0.5)))
				events.append(["barrel_crash", bi, loss])
				_set_troops(troops - loss, "barrel")
			else:
				events.append(["barrel_pass", bi])
	# --- rollers
	for hi in hazards.size():
		var h: Dictionary = hazards[hi]
		if not h.passed and d >= h.d:
			h.passed = true
			var a0: float = h.x0 + h.off
			var a1: float = h.x1 + h.off
			var ov := maxf(0.0, minf(x + hw, a1) - maxf(x - hw, a0))
			var frac := ov / (2.0 * hw)
			var loss := _loss(int(ceil(float(troops) * frac * 0.6 - 0.01)))
			events.append(["roller", hi, loss])
			if loss > 0:
				_set_troops(troops - loss, "roller")
	# --- gates
	for ri in rows.size():
		var r: Dictionary = rows[ri]
		if r.passed or d < r.d:
			continue
		r.passed = true
		for gi in r.gates.size():
			var g: Dictionary = r.gates[gi]
			var gx := gate_x(r, g)
			if absf(x - gx) <= g.w * 0.5:
				r.chosen = gi
				g.used = true
				var before := troops
				if g.op == "gun":
					gun_tier += int(g.v)
				else:
					_set_troops(gate_result(g, troops), "gate")
				events.append(["gate", ri, gi, before, troops, gate_good(g)])
				break
		if r.chosen < 0:
			events.append(["gate_miss", ri])
	if troops <= 0:
		state = LOST
		events.append(["lost"])
		return
	# --- boss phase
	if state == RUN and d >= length:
		state = BOSS
		boss.active = true
		events.append(["boss_start"])
	if state == BOSS:
		_tick_boss(dt)
		if troops <= 0:
			state = LOST
			events.append(["lost"])
			return
	_shoot(dt, hw)

func _tick_boss(dt: float) -> void:
	if not boss.alive:
		return
	var rel: float = boss.d - d
	if rel > 1.8:
		boss.d -= boss.speed * dt
	else:
		boss.bite_t -= dt
		if boss.bite_t <= 0.0:
			boss.bite_t = 0.55
			var loss := _loss(boss.bite)
			events.append(["boss_bite", loss])
			_set_troops(troops - maxi(loss, 1), "boss")
	if boss.minions > 0:
		boss.spawn_t -= dt
		if boss.spawn_t <= 0.0 and rel > 4.0:
			boss.spawn_t = boss.every
			var lane := -2.6 + 2.6 * float(int(_rand() * 3.0))
			var g := _make_group(boss.d - 1.5, lane, boss.minions, "blorb", "rush")
			g.active = true
			groups.append(g)
			events.append(["boss_spawn", groups.size() - 1])

func _shoot(dt: float, hw: float) -> void:
	var rng: float = BASE_RANGE + float(stats.get("range", 0.0))
	var best := 1e9
	var kind := ""
	var tgt = null
	var tgt_i := -1
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		if not g.alive: continue
		var rel: float = g.d - d
		if rel >= -0.2 and rel < rng and rel < best and absf(g.x - x) < hw + group_radius(g):
			best = rel; kind = "group"; tgt = g; tgt_i = gi
	for bi in barrels.size():
		var b: Dictionary = barrels[bi]
		if not b.alive: continue
		var rel: float = b.d - d
		if rel >= 0.0 and rel < rng and rel < best and absf(b.x - x) < hw + 0.35:
			best = rel; kind = "barrel"; tgt = b; tgt_i = bi
	for ri in rows.size():
		var r: Dictionary = rows[ri]
		if r.passed: continue
		var rel: float = r.d - d
		if rel >= rng or rel >= best: break
		for gi in r.gates.size():
			var g: Dictionary = r.gates[gi]
			if g.shoot > 0.0 and absf(x - gate_x(r, g)) <= g.w * 0.5:
				best = rel; kind = "gate"; tgt = g; tgt_i = ri * 100 + gi
		break
	if boss.active and boss.alive:
		var rel: float = boss.d - d
		if rel < best + 2.5 and rel < rng + 6.0:
			best = rel; kind = "boss"; tgt = boss; tgt_i = 0
	target_info = {"kind": kind, "i": tgt_i, "dist": best}
	if tgt == null:
		return
	var dmg := dps() * dt
	match kind:
		"group":
			var before: int = tgt.n
			tgt.hp -= dmg
			tgt.hit_t = 0.12
			tgt.n = maxi(0, int(ceil(tgt.hp / tgt.uhp - 0.0001)))
			if tgt.n < before:
				kills += before - tgt.n
				events.append(["kill", tgt_i, before - tgt.n])
			if tgt.n <= 0:
				tgt.alive = false
				events.append(["group_dead", tgt_i])
		"barrel":
			tgt.hp -= dmg
			tgt.hit_t = 0.12
			if tgt.hp <= 0.0:
				tgt.alive = false
				var before := troops
				if tgt.op == "gun":
					gun_tier += int(tgt.v)
				elif tgt.op == "coin":
					bonus_coins += int(tgt.v)
				else:
					_set_troops(gate_result({"op": tgt.op, "v": tgt.v}, troops), "barrel")
				events.append(["barrel_break", tgt_i, before, troops])
		"gate":
			var r: Dictionary = rows[tgt_i / 100]
			var before_label := gate_label(tgt)
			var delta: float = tgt.shoot * dmg
			tgt.v += delta
			if r.seesaw:
				for ogi in r.gates.size():
					if ogi != tgt_i % 100:
						r.gates[ogi].v -= delta
			if gate_label(tgt) != before_label:
				events.append(["gate_tick", tgt_i / 100, tgt_i % 100])
		"boss":
			tgt.hp -= dmg
			tgt.hit_t = 0.1
			if tgt.hp <= 0.0:
				tgt.alive = false
				state = WON
				events.append(["boss_dead"])
				events.append(["won"])

func stars() -> int:
	if state != WON:
		return 0
	var s := 1
	if troops >= int(lv.get("s2", 999999)): s = 2
	if troops >= int(lv.get("s3", 999999)): s = 3
	return s

func coins_earned() -> int:
	if state != WON:
		return int(float(kills) * 0.1 * float(stats.get("coin", 1.0)))
	return int((10.0 + float(troops) * 0.6 + float(kills) * 0.15 + float(bonus_coins)) * float(stats.get("coin", 1.0)))
