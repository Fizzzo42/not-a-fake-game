class_name WorldView
extends Node3D
## Renders a RunSim (or the menu showcase). Crowds use MultiMesh (1 draw call per crowd), all models share
## one toon shader + palette, particles are GPU-animated, nothing allocates per frame in the hot loops.

const SLOTS := 100
const UNIT_SCALE := 1.25
const ENEMY_SCALE := 1.3
const BOSS_SCALE := 1.6
const ENEMY_CAP := 480
const SEG_LEN := 20.0
const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const GOOD_COL := Color("3d9bff")
const BAD_COL := Color("ff4d5e")
const POWER_COL := Color("ffb02e")

var sim: RunSim
var world_idx := 0
var wdef: Dictionary
var cam: Camera3D
var fx: FxSystem
var env: Environment
var level_root: Node3D
var sky: MeshInstance3D
var weapon: Dictionary = Defs.WEAPONS[0]
var squad_color := Color("4aa3ff")

# squad
var squad_mm: MultiMesh
var squad_mat: ShaderMaterial
var commander: MeshInstance3D
var hat_mi: MeshInstance3D
var cmd_mat: ShaderMaterial
var hat_mat: ShaderMaterial
var run_blend := 0.0
var started_view := false
var slots := PackedVector2Array()
var unit_pos := PackedVector3Array()
var unit_scale := PackedFloat32Array()
var shown := 0
var squad_x := 0.0
var squad_front := 0.0
var squad_vx := 0.0
var counter: Label3D
var counter_pop := 0.0
var flash := 0.0
var showcase_count := 14
var cmd_front_z := 0.0   # z of the commander when standing in front of the hub squad (camera frames it)

# enemies
var blorb_mm: MultiMesh
var blorb_mat: ShaderMaterial
var enemy_slots := PackedVector2Array()
var group_labels := {}
var group_shown := {}
var chonks := {}
# level objects
var row_nodes: Array = []
var barrel_nodes: Array = []
var roller_nodes: Array = []
var boss_mi: MeshInstance3D
var boss_mat: ShaderMaterial
var boss_dead_t := -1.0
# camera
var cam_mode := "menu"
var cam_pos := Vector3(0, 2, -6)
var cam_look := Vector3(0, 0.5, 0)
var shake := 0.0
var fov_kick := 0.0
var fov_base := 54.0
var squad_punch := 0.0
var shot_acc := 0.0
var time := 0.0
var city: CityView = null
var ring: MeshInstance3D
var ring_mat: ShaderMaterial
var squad_xv := 0.0
var unit_vel := PackedVector3Array()
var cam_dist := 13.0

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.2
	cam.far = 340.0
	add_child(cam)
	cam.current = true
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.fog_enabled = true
	env.fog_density = 0.0032   # light haze only: the player must read gates/enemies far down the lane
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)
	sky = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 140.0; sm.height = 280.0; sm.radial_segments = 24; sm.rings = 12
	sky.mesh = sm
	var skm := ShaderMaterial.new()
	skm.shader = preload("res://game/view/sky.gdshader")
	sky.material_override = skm
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	fx = FxSystem.new()
	add_child(fx)
	# formation slots (phyllotaxis = natural looking blob that grows from the centre)
	for i in SLOTS:
		var r := RunSim.SPACING * sqrt(float(i) + 0.5)
		var a := float(i) * 2.39996
		slots.append(Vector2(r * cos(a), r * sin(a) * 1.12))
	for i in 60:
		var r := 0.4 * sqrt(float(i) + 0.5)
		var a := float(i) * 2.39996
		enemy_slots.append(Vector2(r * cos(a), r * sin(a)))
	unit_pos.resize(SLOTS)
	unit_scale.resize(SLOTS)
	unit_vel.resize(SLOTS)
	_build_squad()

func _build_squad() -> void:
	ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.orientation = PlaneMesh.FACE_Y
	ring.mesh = q
	ring_mat = ShaderMaterial.new()
	ring_mat.shader = preload("res://game/view/ring.gdshader")
	ring.material_override = ring_mat
	ring.position.y = 0.06
	ring.extra_cull_margin = 4.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	squad_mm = MultiMesh.new()
	squad_mm.transform_format = MultiMesh.TRANSFORM_3D
	squad_mm.use_colors = true
	squad_mm.use_custom_data = true
	squad_mm.mesh = Assets.mesh("soldier")
	squad_mm.instance_count = SLOTS
	for i in SLOTS:
		squad_mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	squad_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = squad_mm
	squad_mat = Assets.mat("mm", Color.WHITE, true)
	mi.material_override = squad_mat
	mi.custom_aabb = AABB(Vector3(-50, -5, -2000), Vector3(100, 20, 2100))
	add_child(mi)
	commander = MeshInstance3D.new()
	commander.mesh = Assets.mesh("commander")
	commander.scale = Vector3.ONE * 1.65
	add_child(commander)
	hat_mi = MeshInstance3D.new()
	commander.add_child(hat_mi)
	counter = Label3D.new()
	counter.font = FONT
	counter.font_size = 140
	counter.outline_size = 28
	counter.pixel_size = 0.0065
	counter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	counter.no_depth_test = true
	counter.render_priority = 8
	counter.outline_render_priority = 7
	counter.outline_modulate = Color(0.1, 0.12, 0.3)
	add_child(counter)
	blorb_mm = MultiMesh.new()
	blorb_mm.transform_format = MultiMesh.TRANSFORM_3D
	blorb_mm.use_colors = true
	blorb_mm.use_custom_data = true
	blorb_mm.mesh = Assets.mesh("blorb")
	blorb_mm.instance_count = ENEMY_CAP
	for i in ENEMY_CAP:
		blorb_mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	blorb_mm.visible_instance_count = 0
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = blorb_mm
	blorb_mat = Assets.mat("mm", Color.WHITE, true)
	blorb_mat.set_shader_parameter("bob_amount", 0.05)
	blorb_mat.set_shader_parameter("bob_speed", 7.0)
	blorb_mat.set_shader_parameter("breathe", 0.07)
	bmi.material_override = blorb_mat
	bmi.custom_aabb = AABB(Vector3(-50, -5, -2000), Vector3(100, 20, 2100))
	add_child(bmi)

func set_look(col: Color, hat: String, wpn: Dictionary) -> void:
	if ring_mat: ring_mat.set_shader_parameter("color", Vector3(col.r, col.g, col.b))
	squad_color = col
	weapon = wpn
	for i in SLOTS:
		squad_mm.set_instance_color(i, col)
	if cmd_mat == null:
		cmd_mat = Assets.mat("char", col, true)
		hat_mat = Assets.mat("char", col, true)
	cmd_mat.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	hat_mat.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	commander.material_override = cmd_mat
	hat_mi.mesh = Assets.mesh("hat_" + hat)
	hat_mi.material_override = hat_mat

# ======================================================================== build
func build(level: Dictionary, run_sim: RunSim) -> void:
	sim = run_sim
	if level_root:
		level_root.free()
	row_nodes.clear(); barrel_nodes.clear(); roller_nodes.clear()
	group_labels.clear(); group_shown.clear(); chonks.clear()
	boss_mi = null
	boss_dead_t = -1.0
	level_root = Node3D.new()
	add_child(level_root)
	city = null
	if level.get("city", false):
		_build_city()
		return
	world_idx = int(level.get("world", 0))
	wdef = Defs.WORLDS[world_idx]
	Assets.set_world_palette(wdef.palette)
	blorb_mm.mesh = Assets.mesh({"meadow": "blorb", "candy": "blorb_candy", "snow": "blorb_snow"}.get(str(wdef.palette), "blorb"))
	env.fog_light_color = wdef.fog
	env.background_color = wdef.sky_bottom
	sky.material_override.set_shader_parameter("top", wdef.sky_top)
	sky.material_override.set_shader_parameter("bottom", wdef.sky_bottom)
	var length := float(level.get("length", 60))
	var total := length + 60.0
	# track + ground
	var tm := Assets.mesh("track")
	var envm := Assets.mat("env")
	var seg_z := 40.0
	while seg_z > -total:
		var t := MeshInstance3D.new()
		t.mesh = tm
		t.material_override = envm
		t.position = Vector3(0, 0, seg_z)
		level_root.add_child(t)
		seg_z -= SEG_LEN
	var g := MeshInstance3D.new()
	g.mesh = Assets.mesh("ground")
	g.material_override = envm
	g.scale = Vector3(12, 1, 12)
	g.position = Vector3(0, -0.01, -total * 0.5)
	level_root.add_child(g)
	_scatter_props(total)
	if sim == null:
		_reset_squad(showcase_count)
		return
	# boss arena
	var arena := MeshInstance3D.new()
	arena.mesh = Assets.mesh("arena")
	arena.material_override = envm
	arena.position = Vector3(0, 0.0, -(length + 9.0))
	level_root.add_child(arena)
	var flag_m := Assets.mesh("flag")
	var pm := Assets.mat("prop")
	for k in 8:
		var a := PI * 0.15 + PI * 0.7 * k / 7.0
		var f := MeshInstance3D.new()
		f.mesh = flag_m
		f.material_override = pm
		f.position = Vector3(cos(a) * 7.6 * (1 if k % 2 == 0 else -1), 0, -(length + 9.0) - sin(a) * 6.0)
		f.rotation.y = randf() * TAU
		level_root.add_child(f)
	_build_rows()
	_build_barrels()
	_build_hazards()
	boss_mi = MeshInstance3D.new()
	boss_mi.mesh = Assets.mesh("boss")
	boss_mat = Assets.mat("char", wdef.boss, true)
	boss_mat.set_shader_parameter("ao_height", 2.5)
	boss_mi.material_override = boss_mat
	boss_mi.position = Vector3(0, 0, -(sim.boss.d + 1.8))
	boss_mi.scale = Vector3.ONE * BOSS_SCALE
	level_root.add_child(boss_mi)
	for gi in sim.groups.size():
		_make_group_visual(gi)
	_reset_squad(sim.troops)

func _build_city() -> void:
	world_idx = 0
	wdef = Defs.WORLDS[0]
	Assets.set_world_palette(wdef.palette)
	env.fog_light_color = wdef.fog
	env.background_color = wdef.sky_bottom
	sky.material_override.set_shader_parameter("top", wdef.sky_top)
	sky.material_override.set_shader_parameter("bottom", wdef.sky_bottom)
	city = CityView.new()
	level_root.add_child(city)
	city.build(cam)
	_reset_squad(showcase_count)
	squad_x = CityView.PLAZA_SQUAD.x
	squad_front = CityView.PLAZA_SQUAD.z - _squad_r(showcase_count)
	for i in shown:
		unit_pos[i] = Vector3(squad_x + slots[i].x, 0, squad_front + _squad_r(showcase_count) + 0.1 + slots[i].y)
	commander.position = Vector3(squad_x, 0, squad_front - 0.35)
	cam_mode = "city"

func _reset_squad(n: int) -> void:
	shown = 0
	squad_x = 0.0
	squad_xv = 0.0
	for i in SLOTS: unit_vel[i] = Vector3.ZERO
	squad_front = 0.0
	for i in mini(n, SLOTS):
		unit_pos[i] = Vector3(slots[i].x, 0, slots[i].y + _squad_r(n))
		unit_scale[i] = 1.0
	shown = mini(n, SLOTS)
	squad_mm.visible_instance_count = shown
	blorb_mm.visible_instance_count = 0

func _scatter_props(total: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 + world_idx * 77
	var names: Array = wdef.props
	var weights := [0.34, 0.26, 0.24, 0.16]
	var lists := [[], [], [], []]
	var z := 30.0
	while z > -total - 20.0:
		for side in [-1.0, 1.0]:
			for layer in 2:
				var r := rng.randf()
				var k := 0
				var acc := 0.0
				for j in 4:
					acc += weights[j]
					if r <= acc:
						k = j; break
				var xx: float = side * (rng.randf_range(5.3, 9.0) if layer == 0 else rng.randf_range(9.5, 19.0))
				var s := rng.randf_range(0.8, 1.3) * (1.0 if layer == 0 else 1.25)
				lists[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(xx, 0, z + rng.randf_range(-1.5, 1.5))))
		z -= rng.randf_range(2.6, 4.2)
	var pm := Assets.mat("prop")
	for k in 4:
		_mm_static(Assets.mesh(names[k]), pm, lists[k])
	var hills := []
	z = 20.0
	while z > -total - 40.0:
		for side in [-1.0, 1.0]:
			hills.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.8, 1.6), 1) * rng.randf_range(1.0, 1.8)), Vector3(side * rng.randf_range(30, 46), -0.2, z)))
		z -= rng.randf_range(18, 26)
	_mm_static(Assets.mesh("hill"), Assets.mat("env"), hills)

func _mm_static(m: Mesh, mat: Material, xf: Array) -> void:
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
	level_root.add_child(mi)

func _label(text: String, size: int, col: Color, outline := Color(0.1, 0.1, 0.25)) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.font_size = size
	l.outline_size = maxi(12, size / 6)
	l.pixel_size = 0.0085
	l.text = text
	l.modulate = col
	l.outline_modulate = outline
	l.double_sided = false
	return l

func _gate_col(good: int) -> Color:
	return GOOD_COL if good == 1 else (BAD_COL if good == -1 else POWER_COL)

func _build_rows() -> void:
	var post_m := Assets.mesh("gate_post")
	var beam_m := Assets.mesh("gate_beam")
	var panel_shader := preload("res://game/view/gate_panel.gdshader")
	for ri in sim.rows.size():
		var r: Dictionary = sim.rows[ri]
		var root := Node3D.new()
		root.position = Vector3(0, 0, -r.d)
		level_root.add_child(root)
		var gates := []
		var post_xs := []
		for gi in r.gates.size():
			var g: Dictionary = r.gates[gi]
			for ex in [g.cx - g.w * 0.5, g.cx + g.w * 0.5]:
				var dup := false
				for px in post_xs:
					if absf(px - ex) < 0.1: dup = true
				if not dup: post_xs.append(ex)
			var col := _gate_col(sim.gate_good(g))
			var panel := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(g.w - 0.3, 1.6)
			panel.mesh = q
			var pmat := ShaderMaterial.new()
			pmat.shader = panel_shader
			pmat.set_shader_parameter("color", Vector3(col.r, col.g, col.b))
			panel.material_override = pmat
			panel.position = Vector3(g.cx, 1.0, 0)
			root.add_child(panel)
			var beam := MeshInstance3D.new()
			beam.mesh = beam_m
			beam.material_override = Assets.mat("char", col.lerp(Color.WHITE, 0.15))
			beam.scale = Vector3(g.w, 1, 1)
			beam.position = Vector3(g.cx, 1.92, 0)
			root.add_child(beam)
			var lab := _label(sim.gate_label(g), 150 if g.op != "gun" else 110, Color.WHITE, col.darkened(0.55))
			lab.position = Vector3(g.cx, 1.2, 0.05)
			lab.rotation_degrees.x = -12
			root.add_child(lab)
			var prev := _label("", 70, Color(1, 1, 0.85), Color(0.1, 0.1, 0.2))
			prev.position = Vector3(g.cx, 0.5, 0.06)
			prev.rotation_degrees.x = -12
			root.add_child(prev)
			gates.append({"panel": panel, "mat": pmat, "beam": beam, "label": lab, "prev": prev, "good": sim.gate_good(g), "text": "", "ptext": "", "fade": 0.0})
		for px in post_xs:
			var post := MeshInstance3D.new()
			post.mesh = post_m
			post.material_override = Assets.mat("char", Color(1, 1, 1))
			post.position = Vector3(px, 0, 0)
			root.add_child(post)
		row_nodes.append({"root": root, "gates": gates, "done": false, "t": 0.0})

func _build_barrels() -> void:
	var bm := Assets.mesh("barrel")
	for bi in sim.barrels.size():
		var b: Dictionary = sim.barrels[bi]
		var col := Color("ff5d5d")
		match b.op:
			"gun": col = Color("ffb02e")
			"x": col = Color("b06bff")
			"coin": col = Color("ffd23c")
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = Assets.mat("char", col)
		mi.position = Vector3(b.x, 0, -b.d)
		level_root.add_child(mi)
		var hp := _label(str(int(ceil(b.hp))), 110, Color.WHITE)
		hp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hp.position = Vector3(0, 1.35, 0)
		mi.add_child(hp)
		var rw_text := ""
		match b.op:
			"+": rw_text = "+%d" % int(b.v)
			"x": rw_text = "x%d" % int(b.v)
			"gun": rw_text = "GUN+%d" % int(b.v)
			"coin": rw_text = "+%d coins" % int(b.v)
		var rw := _label(rw_text, 80, Color("fff27a"))
		rw.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rw.position = Vector3(0, 1.95, 0)
		mi.add_child(rw)
		barrel_nodes.append({"mi": mi, "hp": hp, "last": int(ceil(b.hp)), "punch": 0.0, "dead": false})

func _build_hazards() -> void:
	var rm := Assets.mesh("roller")
	var pm := Assets.mat("char")
	for h in sim.hazards:
		var root := Node3D.new()
		root.position = Vector3(0, 0.42, -h.d)
		level_root.add_child(root)
		var width: float = h.x1 - h.x0
		var n := maxi(1, int(round(width / 1.8)))
		var rolls := []
		for k in n:
			var m := MeshInstance3D.new()
			m.mesh = rm
			m.material_override = pm
			m.scale = Vector3(width / n / 1.8, 1, 1)
			m.position = Vector3(h.x0 + (k + 0.5) * width / n, 0, 0)
			root.add_child(m)
			rolls.append(m)
		roller_nodes.append({"root": root, "rolls": rolls})
	var fm := Assets.mesh("fence")
	var fmat := Assets.mat("prop")
	for w in sim.walls:
		var zz: float = w.d0
		while zz < w.d1:
			var f := MeshInstance3D.new()
			f.mesh = fm
			f.material_override = fmat
			f.position = Vector3(w.x, 0, -zz)
			level_root.add_child(f)
			zz += 2.0

func _make_group_visual(gi: int) -> void:
	var g: Dictionary = sim.groups[gi]
	var lab := _label(str(g.n), 120, Color("ffe1e6"), Color(0.35, 0.05, 0.15))
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.render_priority = 6
	lab.outline_render_priority = 5
	level_root.add_child(lab)
	group_labels[gi] = lab
	group_shown[gi] = mini(g.n, 60)
	if g.kind == "chonk":
		var arr := []
		for k in mini(g.n, 6):
			var m := MeshInstance3D.new()
			m.mesh = Assets.mesh("chonk")
			m.material_override = Assets.mat("char", Color(wdef.enemy).darkened(0.1), true)
			level_root.add_child(m)
			arr.append(m)
		chonks[gi] = arr

func _squad_r(n: int) -> float:
	return RunSim.SPACING * sqrt(float(mini(maxi(n, 1), SLOTS))) * 1.12

func group_center(gi: int) -> Vector3:
	var g: Dictionary = sim.groups[gi]
	var r := 0.6 if g.kind == "chonk" else 0.4 * sqrt(float(mini(g.n, 60)))
	return Vector3(g.x, 0, -(g.d + r))

# ======================================================================== per frame
func update_view(dt: float, troops_now: int) -> void:
	time += dt
	fx.advance(dt)
	flash = maxf(0.0, flash - dt * 2.5)
	squad_mat.set_shader_parameter("flash", flash * 0.7)
	if sim:
		# under-damped spring follow of the sim position: the squad slides, overshoots a touch and settles
		var r := Spring.step(squad_x, squad_xv, sim.x, 15.0, 0.5, dt)
		squad_x = r[0]; squad_xv = r[1]
		squad_vx = lerpf(squad_vx, squad_xv, minf(1.0, dt * 12.0))
		squad_front = -sim.d
	_update_squad(dt, troops_now)
	if sim:
		_update_enemies(dt)
		_update_rows(dt)
		_update_barrels(dt)
		_update_hazards(dt)
		_update_boss(dt)
		_update_shooting(dt)
	if city:
		city.update(dt)
	_update_camera(dt)

func _update_squad(dt: float, troops_now: int) -> void:
	var target_n := mini(troops_now, SLOTS)
	var r := _squad_r(troops_now)
	var cz := squad_front + r + 0.1
	cmd_front_z = cz + r + 0.45
	if shown < target_n:
		var add := mini(target_n - shown, maxi(1, int(ceil(dt * 90.0))))
		for k in add:
			var i := shown
			unit_pos[i] = Vector3(squad_x + slots[i].x * 0.3, 0, cz + slots[i].y * 0.3)
			unit_scale[i] = 0.0
			shown += 1
			if k % 3 == 0:
				fx.troop_spawn(Vector3(squad_x + slots[i].x, 0, cz + slots[i].y), squad_color)
	elif shown > target_n:
		var rem := mini(shown - target_n, maxi(1, int(ceil(dt * 140.0))))
		for k in rem:
			shown -= 1
			if k % 2 == 0:
				fx.troop_lost(unit_pos[shown])
	var yaw := clampf(-squad_vx * 0.035, -0.35, 0.35)
	if city:
		yaw = PI + sin(time * 0.7) * 0.25
	var running := sim != null and sim.state == RunSim.RUN
	var moving := running and started_view
	run_blend = move_toward(run_blend, 1.0 if moving else 0.0, dt * 4.0)
	for m in [squad_mat, cmd_mat, hat_mat]:
		if m:
			m.set_shader_parameter("run_amount", run_blend)
			m.set_shader_parameter("breathe", 0.035 * (1.0 - run_blend))
	var follow := minf(1.0, dt * (9.0 if running else 4.0))
	ring.visible = shown > 0 and (sim != null or city != null)
	if ring.visible:
		var rr := r + 0.35
		ring.position = Vector3(squad_x, 0.06, cz)
		ring.scale = ring.scale.lerp(Vector3(rr, 1.0, rr * 1.1), minf(1.0, dt * 8.0))
	squad_punch = maxf(0.0, squad_punch - dt * 3.0)
	var punch := 1.0 + 0.35 * sin(squad_punch * PI) * squad_punch
	for i in shown:
		var s := slots[i]
		var tgt := Vector3(squad_x + s.x, 0, cz + s.y)
		# each soldier springs to its slot; rear ranks are softer so the blob jiggles and trails on turns
		var f := (14.0 if running else 8.0) - 5.0 * clampf(s.y / 2.5, 0.0, 1.0)
		var sr := Spring.step(unit_pos[i], unit_vel[i], tgt, f, 0.42, dt)
		unit_pos[i] = sr[0]; unit_vel[i] = sr[1]
		unit_pos[i].z = minf(unit_pos[i].z, tgt.z + 0.6)
		var sc := unit_scale[i]
		if sc < 1.0:
			sc = minf(1.0, sc + dt * 3.5)
			unit_scale[i] = sc
		var disp := sc
		if sc < 1.0:
			var c1 := 1.70158
			var c3 := c1 + 1.0
			disp = 1.0 + c3 * pow(sc - 1.0, 3.0) + c1 * pow(sc - 1.0, 2.0)
		squad_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(1.0, punch, 1.0) * maxf(disp * UNIT_SCALE, 0.01)), unit_pos[i]))
	squad_mm.visible_instance_count = shown
	commander.visible = troops_now > 0
	var cmd_z := (cz + r + 0.45) if city else (squad_front - 0.35)   # hub: commander stands in front, facing the camera
	commander.position = commander.position.lerp(Vector3(squad_x, 0, cmd_z), follow)
	commander.rotation.y = yaw
	counter.visible = sim != null and troops_now > 0
	if counter.visible:
		var txt := str(troops_now)
		if counter.text != txt:
			counter.text = txt
			counter_pop = 1.0
		counter_pop = maxf(0.0, counter_pop - dt * 4.0)
		counter.scale = Vector3.ONE * (1.0 + 0.35 * counter_pop)
		counter.position = Vector3(squad_x, 1.25 + r * 0.25, cz)
		counter.modulate = Color(1, 1, 1)

func _update_enemies(dt: float) -> void:
	var n := 0
	var ecol: Color = wdef.enemy
	for gi in sim.groups.size():
		if not group_labels.has(gi):
			_make_group_visual(gi)
		var g: Dictionary = sim.groups[gi]
		var lab: Label3D = group_labels[gi]
		var rel: float = g.d - sim.d
		var vis: bool = g.alive and rel < 160.0
		lab.visible = vis
		if g.kind == "chonk":
			var arr: Array = chonks[gi]
			for k in arr.size():
				var m: MeshInstance3D = arr[k]
				m.visible = vis and k < g.n
				if m.visible:
					var o := Vector2(0, 0) if arr.size() == 1 else Vector2(cos(k * 2.4) * 0.7, sin(k * 2.4) * 0.5)
					var hop := absf(sin(time * (7.0 if g.active else 2.5) + k)) * (0.18 if g.active else 0.04)
					m.position = Vector3(g.x + o.x, hop, -(g.d + 0.6) + o.y)
					m.material_override.set_shader_parameter("flash", 0.6 if g.hit_t > 0.0 else 0.0)
					# brute hit reaction: squash + recoil while flashing, jelly back otherwise
					var hit_k: float = clampf(g.hit_t / 0.12, 0.0, 1.0)
					var wob := sin(time * 40.0 + k) * 0.06 * hit_k
					m.scale = Vector3(1.0 + 0.18 * hit_k + wob, 1.0 - 0.2 * hit_k - wob, 1.0 + 0.18 * hit_k + wob)
					m.position.z -= 0.12 * hit_k
			g.hit_t = maxf(0.0, g.hit_t - dt)
			if vis:
				lab.text = str(int(ceil(g.hp)))
				lab.position = Vector3(g.x, 3.0, -(g.d + 0.6))
			continue
		if not vis:
			continue
		var c := group_center(gi)
		var shown_n := mini(g.n, 60)
		var prev: int = group_shown.get(gi, shown_n)
		if shown_n < prev:
			for k in range(shown_n, mini(prev, shown_n + 4)):
				var s := enemy_slots[k]
				fx.enemy_pop(Vector3(c.x + s.x, 0, c.z + s.y), ecol)
			Sfx.play("pop", randf_range(0.9, 1.2))
		group_shown[gi] = shown_n
		var hop := 1.0 if g.active else 0.0
		var hit: bool = g.hit_t > 0.0
		var hf := int(time * 24.0)
		for k in shown_n:
			if n >= ENEMY_CAP: break
			var s := enemy_slots[k]
			var p := Vector3(c.x + s.x, 0, c.z + s.y)
			# hit reaction: a rotating subset of the blob squashes, recoils and flashes white
			var react := hit and (k + hf) % 3 == 0
			var sq := Vector3(1.22, 0.74, 1.22) if react else Vector3.ONE
			if react: p.z -= 0.06
			blorb_mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, sin(time * 3.0 + k) * 0.25 * hop).scaled(sq * ENEMY_SCALE), p))
			blorb_mm.set_instance_color(n, ecol)
			blorb_mm.set_instance_custom_data(n, Color(fmod(float(k) * 0.137, 1.0), 0.65 if react else 0.0, 0, 0))
			n += 1
		g.hit_t = maxf(0.0, g.hit_t - dt)
		lab.text = str(g.n)
		lab.position = Vector3(c.x, 1.3 + 0.4 * sqrt(float(shown_n)) * 0.3, c.z)
	blorb_mm.visible_instance_count = n

func _update_rows(dt: float) -> void:
	var next_found := false
	for ri in sim.rows.size():
		var r: Dictionary = sim.rows[ri]
		var rn: Dictionary = row_nodes[ri]
		var root: Node3D = rn.root
		root.position.x = r.off
		if r.passed:
			if not rn.done:
				rn.done = true
				rn.t = 0.0
			rn.t += dt
			root.visible = rn.t < 0.3
			for gi in rn.gates.size():
				var gn: Dictionary = rn.gates[gi]
				gn.prev.visible = false
				if gi == r.chosen:
					gn.panel.visible = false
					gn.label.visible = rn.t < 0.05
				else:
					var k := maxf(0.0, 1.0 - rn.t * 3.0)
					gn.panel.scale = Vector3(k, k, 1)
					gn.panel.visible = k > 0.0
					gn.label.modulate.a = k
			continue
		var rel: float = r.d - sim.d
		var show_prev := not next_found and rel < 70.0
		next_found = true
		for gi in r.gates.size():
			var g: Dictionary = r.gates[gi]
			var gn: Dictionary = rn.gates[gi]
			var txt := sim.gate_label(g)
			if txt != gn.text:
				gn.text = txt
				gn.label.text = txt
				var good := sim.gate_good(g)
				if good != gn.good:
					gn.good = good
					var col := _gate_col(good)
					gn.mat.set_shader_parameter("color", Vector3(col.r, col.g, col.b))
					gn.label.outline_modulate = col.darkened(0.55)
					gn.beam.material_override = Assets.mat("char", col.lerp(Color.WHITE, 0.15))
				gn.fade = 1.0
			gn.fade = maxf(0.0, gn.fade - dt * 5.0)
			gn.mat.set_shader_parameter("flash", gn.fade * 0.5)
			gn.label.scale = Vector3.ONE * (1.0 + gn.fade * 0.25)
			gn.prev.visible = show_prev
			if show_prev:
				var pt := ""
				if g.op == "gun":
					pt = "dmg x%.1f" % (1.0 + 0.5 * (sim.gun_tier + int(g.v)))
				else:
					pt = "= %d" % maxi(0, sim.gate_result(g, sim.troops))
				if pt != gn.ptext:
					gn.ptext = pt
					gn.prev.text = pt

func _update_barrels(dt: float) -> void:
	for bi in sim.barrels.size():
		var b: Dictionary = sim.barrels[bi]
		var bn: Dictionary = barrel_nodes[bi]
		if bn.dead:
			continue
		if not b.alive:
			continue
		var hpv := int(ceil(b.hp))
		if hpv != bn.last:
			bn.last = hpv
			bn.hp.text = str(hpv)
			bn.punch = 1.0
		bn.punch = maxf(0.0, bn.punch - dt * 6.0)
		bn.mi.scale = Vector3(1.0 + 0.12 * bn.punch, 1.0 - 0.08 * bn.punch, 1.0 + 0.12 * bn.punch)

func kill_barrel(bi: int) -> void:
	var bn: Dictionary = barrel_nodes[bi]
	bn.dead = true
	bn.mi.visible = false

func _update_hazards(dt: float) -> void:
	for hi in sim.hazards.size():
		var h: Dictionary = sim.hazards[hi]
		var rn: Dictionary = roller_nodes[hi]
		rn.root.position.x = h.off
		for m in rn.rolls:
			m.rotation.x += dt * 5.0

func _update_boss(dt: float) -> void:
	if boss_mi == null:
		return
	var b: Dictionary = sim.boss
	if boss_dead_t >= 0.0:
		boss_dead_t += dt
		var k := maxf(0.0, 1.0 - boss_dead_t * 2.0)
		boss_mi.scale = Vector3(1.0 + (1.0 - k) * 0.4, k, 1.0 + (1.0 - k) * 0.4) * BOSS_SCALE
		boss_mi.visible = k > 0.0
		return
	var rel: float = b.d - sim.d
	boss_mi.visible = rel < 200.0
	var walking: bool = b.active and rel > 1.8
	var bob := absf(sin(time * (4.0 if walking else 1.6))) * (0.12 if walking else 0.05)
	boss_mi.position = Vector3(0, bob, -(b.d + 1.8))
	boss_mi.rotation.z = sin(time * 4.0) * (0.05 if walking else 0.015)
	var s := 1.0 + 0.03 * sin(time * 2.0)
	var hs := 0.06 if b.hit_t > 0.0 else 0.0
	boss_mi.scale = Vector3(s + hs, 2.0 - s - hs, s + hs) * BOSS_SCALE
	boss_mat.set_shader_parameter("flash", 0.45 if b.hit_t > 0.0 else 0.0)
	b.hit_t = maxf(0.0, b.hit_t - dt)

func boss_die() -> void:
	boss_dead_t = 0.0
	var p := boss_mi.position + Vector3(0, 2.2, 0)
	fx.explosion(p, 2.6, Color(1.0, 0.55, 0.25))
	fx.coins(p, 18)
	fx.confetti_rain(Vector3(sim.x, 0, -sim.d - 2.0), 120)
	add_shake(0.9)

func target_point() -> Vector3:
	var ti: Dictionary = sim.target_info
	match ti.get("kind", ""):
		"group":
			var c := group_center(ti.i)
			var g: Dictionary = sim.groups[ti.i]
			var rr := 0.5 if g.kind == "chonk" else 0.4 * sqrt(float(mini(g.n, 60)))
			return c + Vector3(randf_range(-rr, rr), 0.25 + (0.6 if g.kind == "chonk" else 0.0), randf_range(-rr, rr) * 0.6)
		"barrel":
			var b: Dictionary = sim.barrels[ti.i]
			return Vector3(b.x + randf_range(-0.2, 0.2), randf_range(0.3, 0.8), -b.d + 0.3)
		"gate":
			var r: Dictionary = sim.rows[ti.i / 100]
			var g: Dictionary = r.gates[ti.i % 100]
			return Vector3(sim.gate_x(r, g) + randf_range(-g.w * 0.35, g.w * 0.35), randf_range(0.4, 1.6), -r.d)
		"boss":
			return boss_mi.position + Vector3(randf_range(-1.4, 1.4), randf_range(1.2, 3.4), 1.3)
	return Vector3.ZERO

func _update_shooting(dt: float) -> void:
	if sim.target_info.get("kind", "") == "" or shown == 0 or sim.state == RunSim.WON or sim.state == RunSim.LOST:
		return
	var rate := clampf(sqrt(float(sim.troops)) * 5.0 * float(sim.stats.get("rate", 1.0)), 4.0, 42.0)
	shot_acc += rate * dt
	var hit_sfx := false
	while shot_acc >= 1.0:
		shot_acc -= 1.0
		var i := randi() % mini(shown, 60)
		var from := unit_pos[i] + Vector3(0.025, 0.215, -0.36)
		fx.shot(from, target_point(), weapon)
		hit_sfx = true
	if hit_sfx:
		Sfx.play("shoot")

# ======================================================================== camera
func set_cam_mode(m: String) -> void:
	cam_mode = m

func kick_fov(a: float) -> void:
	fov_kick = clampf(fov_kick + a, -12.0, 14.0)

func punch_squad(a := 1.0) -> void:
	squad_punch = maxf(squad_punch, a)

func add_shake(a: float) -> void:
	shake = minf(1.0, shake + a)

func _update_camera(dt: float) -> void:
	if cam_mode == "city" and city:
		sky.position = cam.global_position
		return
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	var want_pos: Vector3
	var want_look: Vector3
	var fov := 62.0 if portrait else 50.0
	var sx := squad_x
	match cam_mode:
		"menu":
			want_pos = Vector3(1.0 + sin(time * 0.15) * 0.5, 1.7, squad_front - 3.9)
			want_look = Vector3(0, 0.45, squad_front + 1.0)
			fov = 52.0 if portrait else 42.0
		"create":
			if city:   # hub: squad faces the camera in the plaza, so look at the commander from the front
				var cz := cmd_front_z + 0.1   # same squad radius the formation actually uses
				if portrait:
					want_pos = Vector3(sx + 0.4, 1.1, cz + 2.4)
					want_look = Vector3(sx, 0.55, cz)
				else:   # landscape: the editor panel sits centre-bottom, so frame the commander upper-left of it
					want_pos = Vector3(sx + 1.5, 1.35, cz + 3.6)
					want_look = Vector3(sx + 1.25, 0.85, cz)
			else:
				want_pos = Vector3(0.35, 1.0, squad_front - 2.3)
				want_look = Vector3(0, 0.55, squad_front - 0.3)
			fov = 46.0 if portrait else 34.0
		"boss":
			var rb := _squad_r(sim.troops if sim else 10)
			fov = 56.0 if portrait else 50.0
			var db := _frame_dist(fov, portrait, rb, 5.6)
			cam_dist = lerpf(cam_dist, db, minf(1.0, dt * 2.0))
			want_look = Vector3(sx * 0.3, 0.8, squad_front - (6.5 - rb * 0.6 if portrait else 3.2 - rb * 0.6))
			want_pos = want_look + Vector3(sx * 0.1, 0.62, 0.78).normalized() * (cam_dist + 4.0 + rb * 0.8)
		_:
			# Long-view chase cam: the top of the frustum sits just above the horizon (see the whole lane ahead:
			# gates, enemies, the boss), while the squad is framed in the lower part of the screen at a distance
			# that keeps the full lane width + every soldier visible (any squad size, any aspect ratio).
			var r := _squad_r(sim.troops if sim else 10)
			fov = 56.0 if portrait else 48.0
			var aspect := get_viewport().get_visible_rect().size.aspect()
			var tt := tan(deg_to_rad(fov * 0.5))
			var vh := atan(tt / aspect if portrait else tt)          # half vertical fov (rad)
			var theta := vh - deg_to_rad(2.0)                          # pitch: top ray 2 deg above the horizon
			var phi := minf(theta + vh * (0.5 if portrait else 0.62), deg_to_rad(78.0))   # squad angle below horizontal
			var dd := _frame_dist(fov, portrait, r, RunSim.HALF_TRACK + 0.9) * (0.95 if portrait else 1.0)
			cam_dist = lerpf(cam_dist, dd, minf(1.0, dt * 2.0))
			var sc := Vector3(sx * 0.5, 0.0, squad_front + r * 0.9)
			want_pos = sc + Vector3(sx * 0.05, sin(phi), cos(phi)) * cam_dist
			want_look = want_pos + Vector3(0, -sin(theta), -cos(theta)) * 12.0
	var k := minf(1.0, dt * (5.0 if cam_mode == "run" else 2.5))
	cam_pos = cam_pos.lerp(want_pos, k)
	cam_look = cam_look.lerp(want_look, k)
	fov_base = lerpf(fov_base, fov, k)
	fov_kick = lerpf(fov_kick, 0.0, minf(1.0, dt * 5.0))
	cam.fov = fov_base + fov_kick
	shake = maxf(0.0, shake - dt * 1.8)
	var sh := shake * shake * 0.35
	var off := Vector3(sin(time * 47.0) * sh, sin(time * 59.0 + 1.0) * sh, 0)
	cam.look_at_from_position(cam_pos + off, cam_look, Vector3.UP)
	sky.position = cam.global_position

## Camera distance so that `half_w` metres of lane fit horizontally and the squad (radius r) fits vertically.
func _frame_dist(fov: float, portrait: bool, r: float, half_w: float) -> float:
	var a := get_viewport().get_visible_rect().size.aspect()
	var t := tan(deg_to_rad(fov * 0.5))
	var th := t if portrait else t * a        # tan(horizontal half fov)
	var tv := t / a if portrait else t        # tan(vertical half fov)
	var need_w := maxf(half_w, r + 1.0) / th
	var need_v := (r * 1.25 + 3.0) / tv
	return clampf(maxf(need_w, need_v) * 0.86 + 1.0 + r * 0.5, 9.0, 40.0)

func snap_camera() -> void:
	if sim:
		cam_dist = _frame_dist(56.0, get_viewport().get_visible_rect().size.aspect() < 1.0, _squad_r(sim.troops), RunSim.HALF_TRACK + 0.9)
	_update_camera(10.0)
