class_name CityView
extends Node3D
## The hub town: tappable buildings, ambient life, and an iOS-style draggable camera (rubber band + momentum).
## Rendering: every building is one merged mesh (1 draw each), trees/lamps/benches/citizens/clouds are MultiMeshes.

signal building_tapped(action: String)

const TINTS := {"hq": Color("fff6e8"), "tower": Color("e7dcff"), "vault": Color("fff0c9"), "armory": Color("e9e3da"),
	"gym": Color("d8ecff"), "wardrobe": Color("ffd9ea"), "settings": Color("dbf7e4")}
const FOOT := {"hq": 3.2, "tower": 1.4, "vault": 2.0, "armory": 2.0, "gym": 2.0, "wardrobe": 1.7, "settings": 1.5}
const HEIGHT := {"hq": 4.4, "tower": 6.1, "vault": 3.8, "armory": 3.6, "gym": 3.6, "wardrobe": 4.8, "settings": 3.4}
const PLAZA_SQUAD := Vector3(0, 0, 2.4)

var layout: Dictionary
var buildings := {}            # key -> {node, mat, pos, action, label, sub, badge, spring}
var cam: Camera3D
var time := 0.0
# camera pan (focus point on the ground) with rubber band + momentum
var focus := Vector2(0.0, -3.0)        # x, z of the ground point the camera looks at
var vel := Vector2.ZERO
var bounds := Rect2(-6.5, -7.0, 13.0, 12.5)   # allowed focus area (x, z)
var dragging := false
var press_pos := Vector2.ZERO
var last_pos := Vector2.ZERO
var moved := 0.0
var drag_hist: Array = []               # [time, focus]
var anchor := Vector3.ZERO              # ground point held under the finger
var citizens_mm: MultiMesh
var citizens: Array = []
var clouds_mm: MultiMesh
var clouds: Array = []
var intro := 1.0
var labels_on := true
var override_cam: Array = []    # [pos, look] (screenshot harness close-ups)

func build(camera: Camera3D) -> void:
	cam = camera
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://game/core/city_layout.json"))
	var envm := Assets.mat("env")
	var g := MeshInstance3D.new()
	g.mesh = Assets.mesh("city_ground")
	g.material_override = envm
	add_child(g)
	var fo := MeshInstance3D.new()
	fo.mesh = Assets.mesh("city_fountain")
	fo.material_override = Assets.mat("prop")
	add_child(fo)
	for key in layout.buildings:
		var b: Array = layout.buildings[key]
		var pos := Vector3(b[0], 0, -b[1])
		var mi := MeshInstance3D.new()
		mi.mesh = Assets.mesh("city_" + key)
		var m := Assets.mat("prop", TINTS.get(key, Color.WHITE), true)
		m.set_shader_parameter("ao_height", 3.0)
		m.set_shader_parameter("rim_strength", 0.12)
		mi.material_override = m
		mi.position = pos
		mi.rotation.y = atan2(-pos.x, 12.0 - pos.z)
		add_child(mi)
		var lab := _label(str(b[3]), 64, Color.WHITE, Color("2b2140"))
		lab.position = pos + Vector3(0, float(b[5]) + 0.2, 0)
		add_child(lab)
		var sub := _label("", 40, Color("ffe14d"), Color("2b2140"))
		sub.position = lab.position + Vector3(0, -0.55, 0)
		add_child(sub)
		var badge := _label("!", 96, Color.WHITE, Color("e8364a"))
		badge.outline_size = 44
		badge.position = lab.position + Vector3(1.25, 0.25, 0)
		badge.visible = false
		add_child(badge)
		buildings[key] = {"node": mi, "mat": m, "pos": pos, "action": str(b[4]), "label": lab, "sub": sub, "badge": badge,
			"spring": Spring.new(1.0, 16.0, 0.32), "wob": randf() * TAU}
	# trees / bushes as multimeshes
	var tx := []; var bx := []
	for t in layout.trees:
		var xf := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * float(t[2])), Vector3(t[0], 0, -t[1]))
		if t[3]: bx.append(xf)
		else: tx.append(xf)
	_mm(Assets.mesh("m_tree"), Assets.mat("prop"), tx)
	_mm(Assets.mesh("m_bush"), Assets.mat("prop"), bx)
	var lx := []
	for l in layout.lamps:
		lx.append(Transform3D(Basis(), Vector3(l[0], 0, -l[1])))
	_mm(Assets.mesh("city_lamp"), Assets.mat("prop"), lx)
	var bnx := []
	for b in layout.benches:
		bnx.append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[2]))), Vector3(b[0], 0, -b[1])))
	_mm(Assets.mesh("city_bench"), Assets.mat("prop"), bnx)
	var fl := []
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for k in 40:
		var a := rng.randf() * TAU; var r := rng.randf_range(5.6, 14.0)
		fl.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(cos(a) * r, 0, sin(a) * r)))
	_mm(Assets.mesh("m_flowers"), Assets.mat("prop"), fl)
	# walking citizens: shuttle between the plaza and a building door
	citizens_mm = MultiMesh.new()
	citizens_mm.transform_format = MultiMesh.TRANSFORM_3D
	citizens_mm.use_colors = true
	citizens_mm.use_custom_data = true
	citizens_mm.mesh = Assets.mesh("city_citizen")
	var keys := buildings.keys()
	var cols := [Color("ff7ab8"), Color("4aa3ff"), Color("ffcf3f"), Color("5fd36a"), Color("9b6bff"), Color("ff8a2b"), Color("38e1ff")]
	citizens_mm.instance_count = 14
	for i in 14:
		var bk: String = keys[i % keys.size()]
		var bp: Vector3 = buildings[bk].pos
		var dirv := Vector3(bp.x, 0, bp.z).normalized()
		var a: Vector3 = dirv * 4.4 + dirv.cross(Vector3.UP) * randf_range(-0.4, 0.4)
		var bb: Vector3 = bp - dirv * (FOOT[bk] + 0.9) + dirv.cross(Vector3.UP) * randf_range(-0.4, 0.4)
		citizens.append({"a": a, "b": bb, "t": randf(), "sp": randf_range(0.05, 0.09), "dir": 1.0 if i % 2 == 0 else -1.0, "pause": 0.0})
		citizens_mm.set_instance_color(i, cols[i % cols.size()])
		citizens_mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	var cmi := MultiMeshInstance3D.new()
	cmi.multimesh = citizens_mm
	var cm := Assets.mat("mm", Color.WHITE, true)
	cm.set_shader_parameter("bob_amount", 0.05)
	cm.set_shader_parameter("bob_speed", 11.0)
	cmi.material_override = cm
	cmi.custom_aabb = AABB(Vector3(-30, -1, -30), Vector3(60, 5, 60))
	add_child(cmi)
	# clouds drifting overhead
	clouds_mm = MultiMesh.new()
	clouds_mm.transform_format = MultiMesh.TRANSFORM_3D
	clouds_mm.mesh = Assets.mesh("city_cloud")
	clouds_mm.instance_count = 7
	for i in 7:
		clouds.append({"p": Vector3(randf_range(-34, 34), randf_range(5.0, 9.0), randf_range(-40, -24)), "s": randf_range(1.6, 2.6), "sp": randf_range(0.4, 0.9)})
	var clmi := MultiMeshInstance3D.new()
	clmi.multimesh = clouds_mm
	clmi.material_override = Assets.mat("env")
	clmi.custom_aabb = AABB(Vector3(-40, 0, -40), Vector3(80, 20, 80))
	add_child(clmi)
	intro = 1.0

func _mm(m: Mesh, mat: Material, xf: Array) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)

func _label(text: String, size: int, col: Color, outline: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UiKit.FONT
	l.font_size = size
	l.outline_size = int(size * 0.32)
	l.modulate = col
	l.outline_modulate = outline
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	return l

func set_labels(on: bool) -> void:
	labels_on = on
	for key in buildings:
		var b: Dictionary = buildings[key]
		b.label.visible = on
		b.sub.visible = on
		if not on: b.badge.visible = false

func set_info(key: String, sub_text: String, badge: bool) -> void:
	if not buildings.has(key): return
	labels_on = true
	buildings[key].sub.text = sub_text
	buildings[key].label.visible = true
	buildings[key].sub.visible = true
	buildings[key].badge.visible = badge

# ------------------------------------------------------------------ camera
func cam_offset() -> Vector3:
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	return Vector3(0, 19.0, 15.5) if portrait else Vector3(0, 20.0, 15.8)   # landscape: far enough that side + HQ labels fit

func cam_fov() -> float:
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	return 50.0 if portrait else 40.0

func shown_focus() -> Vector2:
	var dim := 6.0
	return Vector2(Spring.rubber_clamp(focus.x, bounds.position.x, bounds.end.x, dim),
		Spring.rubber_clamp(focus.y, bounds.position.y, bounds.end.y, dim))

func cam_pose() -> Array:
	var f := shown_focus()
	var look := Vector3(f.x, 0.0, f.y)
	# intro swoop: start higher and closer to the HQ, ease into place
	var e := intro * intro
	var off := cam_offset() * (1.0 + 0.45 * e) + Vector3(0, 0, -2.0 * e)
	return [look + off, look]

func _ground_at(sp: Vector2) -> Vector3:
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if absf(d.y) < 0.001: return Vector3.ZERO
	var t := -o.y / d.y
	return o + d * t

# ------------------------------------------------------------------ input (called by main while the hub is visible)
func handle_input(e: InputEvent) -> bool:
	var press := false
	var release := false
	var pos := Vector2.ZERO
	var motion := false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		press = e.pressed; release = not e.pressed; pos = e.position
	elif e is InputEventMouseMotion and dragging:   # touch arrives as emulated mouse (emulate_mouse_from_touch)
		motion = true; pos = e.position
	else:
		return false
	if press:
		dragging = true
		press_pos = pos; last_pos = pos; moved = 0.0
		vel = Vector2.ZERO
		drag_hist = [[Time.get_ticks_msec() / 1000.0, focus]]
		var k := _pick(pos)
		if k != "":
			var sp: Spring = buildings[k].spring
			sp.x = 0.9   # squish on touch-down
		return true
	if motion:
		moved += pos.distance_to(last_pos)
		# world-space finger delta (same camera for both points -> 1:1 pan); the camera shows a rubber-banded
		# version of `focus`, so past the edges the content lags behind the finger like iOS overscroll.
		var g0 := _ground_at(last_pos)
		var g1 := _ground_at(pos)
		last_pos = pos
		focus += Vector2(g0.x - g1.x, g0.z - g1.z)
		var now := Time.get_ticks_msec() / 1000.0
		drag_hist.append([now, focus])
		while drag_hist.size() > 2 and now - drag_hist[0][0] > 0.12:
			drag_hist.pop_front()
		return true
	if release and dragging:
		dragging = false
		if moved < 18.0:
			var k := _pick(pos)
			if k != "":
				tap_building(k)
			else:
				for key in buildings:
					buildings[key].spring.target = 1.0
		else:
			var now := Time.get_ticks_msec() / 1000.0
			if drag_hist.size() >= 2:
				var a: Array = drag_hist[0]
				var b: Array = drag_hist[drag_hist.size() - 1]
				var dt := maxf(0.016, float(b[0]) - float(a[0]))
				if now - float(b[0]) < 0.08:
					vel = (Vector2(b[1]) - Vector2(a[1])) / dt
					vel = vel.limit_length(40.0)
		return true
	return false

func tap_building(k: String) -> void:
	var sp: Spring = buildings[k].spring
	sp.x = 0.78
	sp.v = 0.0
	sp.target = 1.0
	Sfx.play("tap", 0.8)
	Game.haptic(15)
	var act: String = buildings[k].action
	get_tree().create_timer(0.16).timeout.connect(func(): building_tapped.emit(act))

## Ray-march the tap ray through each building's footprint cylinder (accurate picking without physics bodies).
func _pick(sp: Vector2) -> String:
	if cam == null: return ""
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	var best := ""
	var best_t := 1e9
	for key in buildings:
		var b: Dictionary = buildings[key]
		var r: float = FOOT[key] * 1.05
		var h: float = HEIGHT[key] + 0.8
		var p: Vector3 = b.pos
		# also accept taps on the floating label
		var ls := cam.unproject_position(b.label.position)
		if not cam.is_position_behind(b.label.position) and ls.distance_to(sp) < 70.0:
			var tl := o.distance_to(b.label.position) - 2.0
			if tl < best_t: best_t = tl; best = key
			continue
		var t := 0.0
		while t < 80.0:
			var q := o + d * t
			if q.y < -0.1: break
			if q.y < h and Vector2(q.x - p.x, q.z - p.z).length() < r:
				if t < best_t: best_t = t; best = key
				break
			t += 0.25
	return best

# ------------------------------------------------------------------ per frame
func update(dt: float, squad_hint := Vector3.ZERO) -> void:
	time += dt
	intro = maxf(0.0, intro - dt * 1.1)
	if not dragging:
		# momentum (iOS-like deceleration), then spring back inside the bounds
		focus += vel * dt
		vel = Spring.decay(vel, dt, 0.02)
		var cl := Vector2(clampf(focus.x, bounds.position.x, bounds.end.x), clampf(focus.y, bounds.position.y, bounds.end.y))
		if cl != focus:
			# outside: kill momentum quickly and spring back (critically damped, like UIScrollView)
			vel = Spring.decay(vel, dt, 1e-6)
			var r := Spring.step(focus, vel, cl, 11.0, 1.0, dt)
			focus = r[0]; vel = r[1]
		if vel.length() < 0.02: vel = Vector2.ZERO
	for key in buildings:
		var b: Dictionary = buildings[key]
		var sp: Spring = b.spring
		sp.update(dt)
		var s: float = sp.x
		var n: MeshInstance3D = b.node
		n.scale = Vector3(1.0 + (1.0 - s) * 0.6, s, 1.0 + (1.0 - s) * 0.6)
		b.label.position.y = b.pos.y + float(layout.buildings[key][5]) + 0.2 + sin(time * 2.0 + b.wob) * 0.08
		b.sub.position.y = b.label.position.y - 0.55
		if b.badge.visible:
			var bt := fmod(time * 1.6 + b.wob, 1.0)
			b.badge.position.y = b.label.position.y + 0.35 + absf(sin(bt * PI)) * 0.45
			b.badge.scale = Vector3(1.0 + 0.15 * (1.0 - absf(sin(bt * PI))), 1.0 - 0.1 * (1.0 - absf(sin(bt * PI))), 1.0)
	_declutter_labels(dt)
	var hq: Dictionary = buildings.get("hq", {})
	if hq:
		hq.label.scale = Vector3.ONE * (1.0 + 0.07 * sin(time * 5.0))
	# citizens shuttle along their path with tiny pauses at both ends
	for i in citizens.size():
		var c: Dictionary = citizens[i]
		if c.pause > 0.0:
			c.pause -= dt
		else:
			c.t += c.sp * dt * c.dir
			if c.t > 1.0 or c.t < 0.0:
				c.t = clampf(c.t, 0.0, 1.0); c.dir = -c.dir; c.pause = randf_range(0.5, 2.0)
		var p: Vector3 = c.a.lerp(c.b, c.t)
		var dv: Vector3 = (c.b - c.a) * c.dir
		var yaw := atan2(dv.x, dv.z)
		citizens_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.6), p))
	for i in clouds.size():
		var c: Dictionary = clouds[i]
		c.p.x += c.sp * dt
		if c.p.x > 38.0: c.p.x = -38.0
		clouds_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * c.s), c.p))
	_apply_cam()

func _apply_cam() -> void:
	if cam == null: return
	var pose := cam_pose() if override_cam.is_empty() else override_cam
	cam.fov = cam_fov() if override_cam.is_empty() else 34.0
	cam.look_at_from_position(pose[0], pose[1], Vector3.UP)

## Fade out labels that collide with a nearer label or sit under the top bar / bottom PLAY area.
func _declutter_labels(dt: float) -> void:
	if cam == null or not labels_on: return
	var vs := get_viewport().get_visible_rect().size
	var top_zone := 205.0
	var bottom_zone := vs.y - 400.0
	var order := buildings.keys()
	order.sort_custom(func(a, b): return cam.global_position.distance_to(buildings[a].label.position) < cam.global_position.distance_to(buildings[b].label.position))
	if order.has("hq"):   # the play building always wins
		order.erase("hq"); order.push_front("hq")
	var placed: Array[Rect2] = []
	for key in order:
		var b: Dictionary = buildings[key]
		var lp: Vector3 = b.label.position
		var target := 1.0
		var r := Rect2()
		if cam.is_position_behind(lp):
			target = 0.0
		else:
			var c := cam.unproject_position(lp)
			var unit := cam.unproject_position(lp + cam.global_transform.basis.x).distance_to(c)
			var w := maxf(str(b.label.text).length(), str(b.sub.text).length() * 0.62) * 0.4 * unit
			var h := 1.35 * unit
			r = Rect2(c.x - w * 0.5, c.y - h * 0.4, w, h)
			if r.end.y > bottom_zone or r.position.y < top_zone or c.x - w * 0.75 < 6.0 or c.x + w * 0.75 > vs.x - 6.0:   # never half off-screen (outlined text is wider than the estimate)
				target = 0.0
			else:
				for o in placed:
					if o.grow(-4.0).intersects(r):
						target = 0.0
						break
		if target > 0.0:
			placed.append(r)
		var a: float = move_toward(b.label.modulate.a, target, dt * 5.0)
		for l in [b.label, b.sub, b.badge]:
			l.modulate.a = a
			l.outline_modulate.a = a
		var pop := 0.85 + 0.15 * a
		b.label.scale = Vector3.ONE * pop if key != "hq" else b.label.scale
