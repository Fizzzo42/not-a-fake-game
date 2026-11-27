class_name FxSystem
extends Node3D
## All particles in 2 draw calls (additive + alpha). Spawning writes one multimesh instance into a ring
## buffer; the shader animates it. Also a small pool of floating number labels.

const CAP_ADD := 512
const CAP_MIX := 2048
const CELL_GLOW := 0
const CELL_SPARK := 1
const CELL_RING := 2
const CELL_STREAK := 3
const CELL_PUFF := 4
const CELL_CONFETTI := 5
const CELL_COIN := 6
const CELL_BUBBLE := 7
const CONFETTI_COLORS := [Color("ff5d7a"), Color("ffd23c"), Color("4aa3ff"), Color("5fd36a"), Color("b06bff"), Color("ffffff")]

var mm_add: MultiMesh
var mm_mix: MultiMesh
var i_add := 0
var i_mix := 0
var now := 0.0
var labels: Array[Label3D] = []
var label_t := PackedFloat32Array()
var label_v: Array[Vector3] = []
var _li := 0

func _ready() -> void:
	var atlas := preload("res://assets/tex/fx_atlas.png")
	mm_add = _make(preload("res://game/view/fx_add.gdshader"), atlas, CAP_ADD)
	mm_mix = _make(preload("res://game/view/fx_mix.gdshader"), atlas, CAP_MIX)
	var font := preload("res://fonts/LilitaOne-Regular.ttf")
	for i in 18:
		var l := Label3D.new()
		l.font = font
		l.font_size = 110
		l.outline_size = 22
		l.pixel_size = 0.006
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		l.visible = false
		add_child(l)
		labels.append(l)
		label_t.append(0.0)
		label_v.append(Vector3.ZERO)

func _make(shader: Shader, atlas: Texture2D, cap: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = cap
	var hidden := Transform3D(Basis(Vector3(0.0, 0.001, 0.0), Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	for i in cap:
		mm.set_instance_transform(i, hidden)
		mm.set_instance_custom_data(i, Color(0, 0, 0, -100.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("atlas", atlas)
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

func reset_time() -> void:
	now = 0.0

func advance(dt: float) -> void:
	now += dt
	RenderingServer.global_shader_parameter_set("g_fx_time", now)
	for i in labels.size():
		if label_t[i] > 0.0:
			label_t[i] -= dt
			var l := labels[i]
			l.position += label_v[i] * dt
			label_v[i].y = maxf(label_v[i].y - 3.0 * dt, 0.3)
			var a := clampf(label_t[i] / 0.35, 0.0, 1.0)
			l.modulate.a = a
			l.outline_modulate.a = a
			var age := 1.0 - label_t[i]
			l.scale = Vector3.ONE * (1.0 + 0.6 * maxf(0.0, 0.15 - age) / 0.15)
			if label_t[i] <= 0.0:
				l.visible = false

## Low-level spawn. add=true -> additive layer.
func p(add: bool, pos: Vector3, vel: Vector3, col: Color, size: float, life: float, grav := 0.0, size_end := 1.0, drag := 0.0, spin := 0.0, cell := 0, stretch := 0.0, delay := 0.0) -> void:
	var b := Basis(Vector3(size, life, grav), Vector3(size_end, drag, spin), Vector3(float(cell), stretch, 0.0))
	if add:
		mm_add.set_instance_transform(i_add, Transform3D(b, pos))
		mm_add.set_instance_custom_data(i_add, Color(vel.x, vel.y, vel.z, now + delay))
		mm_add.set_instance_color(i_add, col)
		i_add = (i_add + 1) % CAP_ADD
	else:
		mm_mix.set_instance_transform(i_mix, Transform3D(b, pos))
		mm_mix.set_instance_custom_data(i_mix, Color(vel.x, vel.y, vel.z, now + delay))
		mm_mix.set_instance_color(i_mix, col)
		i_mix = (i_mix + 1) % CAP_MIX

static func rv(s: float) -> Vector3:
	return Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))

# ---------------- effect recipes ----------------
func muzzle(pos: Vector3, col: Color) -> void:
	p(false, pos, Vector3.ZERO, col.lerp(Color.WHITE, 0.35), randf_range(0.32, 0.45), 0.07, 0.0, 0.6, 0.0, 0.0, CELL_SPARK)

func shot(from: Vector3, to: Vector3, weapon: Dictionary) -> float:
	var dir := to - from
	var dist := dir.length()
	var fxs: String = weapon.fx
	var col: Color = weapon.color
	var spd := 48.0
	match fxs:
		"bubble":
			spd = 26.0
			p(false, from, dir / dist * spd, Color(1, 1, 1, 0.9), 0.28, dist / spd, 0.0, 1.2, 0.0, 0.0, CELL_BUBBLE)
		"star":
			spd = 34.0
			p(false, from, dir / dist * spd, col, 0.36, dist / spd, 0.0, 1.0, 0.0, 12.0, CELL_SPARK)
		"confetti":
			spd = 32.0
			for k in 2:
				p(false, from + rv(0.05), dir / dist * spd + rv(0.8), CONFETTI_COLORS[randi() % 6], 0.14, dist / spd, 0.0, 1.0, 0.0, 14.0, CELL_CONFETTI)
		"rainbow":
			col = Color.from_hsv(fmod(now * 0.8 + randf() * 0.2, 1.0), 0.6, 1.0)
			p(false, from, dir / dist * spd, col, 0.36, dist / spd, 0.0, 1.0, 0.0, 0.0, CELL_STREAK, 5.0)
		_:
			p(false, from, dir / dist * spd, col, 0.34, dist / spd, 0.0, 1.0, 0.0, 0.0, CELL_STREAK, 4.5)
	muzzle(from, col)
	var t := dist / spd
	impact(to, col, t)
	return t

func impact(pos: Vector3, col: Color, delay := 0.0) -> void:
	p(false, pos, Vector3.ZERO, col.lerp(Color.WHITE, 0.3), 0.7, 0.12, 0.0, 1.5, 0.0, 3.0, CELL_SPARK, 0.0, delay)
	for k in 2:
		var v := Vector3(randf_range(-3, 3), randf_range(1.5, 4.5), randf_range(-1, 3))
		p(false, pos, v, col, 0.14, 0.28, 9.0, 0.3, 1.5, 0.0, CELL_GLOW, 0.0, delay)

func enemy_pop(pos: Vector3, col: Color) -> void:
	p(false, pos + Vector3(0, 0.25, 0), Vector3(0, 0.6, 0), Color(1, 1, 1, 0.85), 0.55, 0.35, 0.0, 1.8, 2.0, 1.0, CELL_PUFF)
	p(false, pos + Vector3(0, 0.25, 0), Vector3.ZERO, Color(1, 0.85, 0.35), 0.6, 0.12, 0.0, 1.6, 0.0, 0.0, CELL_SPARK)
	for k in 4:
		p(false, pos + Vector3(0, 0.3, 0), Vector3(randf_range(-2.5, 2.5), randf_range(2, 5), randf_range(-2.5, 2.5)), col.lerp(Color.WHITE, randf() * 0.3), 0.12, 0.6, 12.0, 0.8, 0.5, randf_range(-12, 12), CELL_CONFETTI)

func troop_lost(pos: Vector3) -> void:
	p(false, pos + Vector3(0, 0.2, 0), Vector3(0, 0.8, 0), Color(1, 1, 1, 0.8), 0.4, 0.4, 0.0, 1.8, 2.0, 1.0, CELL_PUFF)
	p(true, pos + Vector3(0, 0.25, 0), Vector3(0, 1.0, 0), Color(1.0, 0.45, 0.4), 0.3, 0.25, 0.0, 0.4, 0.0, 0.0, CELL_SPARK)

func troop_spawn(pos: Vector3, col: Color) -> void:
	p(false, pos + Vector3(0, 0.3, 0), Vector3(0, 1.5, 0), col.lerp(Color.WHITE, 0.4), 0.35, 0.3, 0.0, 0.2, 2.0, 3.0, CELL_SPARK)

func explosion(pos: Vector3, scale := 1.0, col := Color(1.0, 0.6, 0.2)) -> void:
	p(true, pos, Vector3.ZERO, Color(1, 0.95, 0.8), 2.4 * scale, 0.16, 0.0, 1.6, 0.0, 0.0, CELL_GLOW)
	p(false, pos, Vector3.ZERO, Color(1.0, 0.75, 0.25, 0.95), 1.6 * scale, 0.22, 0.0, 1.8, 0.0, 2.0, CELL_SPARK)
	p(false, pos + Vector3(0, 0.05, 0), Vector3.ZERO, col, 0.6 * scale, 0.4, 0.0, 6.0, 0.0, 0.0, CELL_RING)
	for k in int(14 * scale):
		var v := Vector3(randf_range(-1, 1), randf_range(0.2, 1.3), randf_range(-1, 1)).normalized() * randf_range(4, 9) * sqrt(scale)
		p(false, pos, v, col.lerp(Color(1, 0.85, 0.2), randf()), 0.26 * sqrt(scale), randf_range(0.35, 0.6), 10.0, 0.2, 2.5, 0.0, CELL_GLOW)
	for k in int(7 * scale):
		var v := Vector3(randf_range(-1.6, 1.6), randf_range(1.0, 2.6), randf_range(-1.6, 1.6)) * sqrt(scale)
		p(false, pos + rv(0.3 * scale), v, Color(0.97, 0.95, 1.0, 0.9).lerp(Color(0.6, 0.6, 0.7, 0.9), randf() * 0.5), randf_range(0.7, 1.1) * scale, randf_range(0.6, 1.0), -0.8, 2.0, 3.0, randf_range(-2, 2), CELL_PUFF)
	for k in int(8 * scale):
		p(false, pos, Vector3(randf_range(-5, 5), randf_range(4, 9), randf_range(-5, 5)) * sqrt(scale), CONFETTI_COLORS[randi() % 6], 0.16, 1.1, 14.0, 1.0, 0.8, randf_range(-14, 14), CELL_CONFETTI)

func gate_burst(center: Vector3, w: float, col: Color) -> void:
	for k in 26:
		var o := Vector3(randf_range(-w * 0.45, w * 0.45), randf_range(0.2, 1.7), 0)
		p(k % 3 == 0, center + o, Vector3(o.x * 1.5, randf_range(-0.5, 2.5), randf_range(1.0, 4.0)), col.lerp(Color.WHITE, randf() * 0.35), randf_range(0.15, 0.32), randf_range(0.35, 0.6), 4.0, 0.2, 1.5, randf_range(-6, 6), CELL_SPARK if k % 2 == 0 else CELL_GLOW)
	p(false, center + Vector3(0, 0.9, 0), Vector3.ZERO, col.lerp(Color.WHITE, 0.2), 1.2, 0.35, 0.0, 3.5, 0.0, 0.0, CELL_RING)

func coins(pos: Vector3, n: int) -> void:
	for k in n:
		p(false, pos + Vector3(0, 0.5, 0), Vector3(randf_range(-2.5, 2.5), randf_range(4, 7), randf_range(-1, 2.5)), Color.WHITE, 0.32, 0.9, 13.0, 0.8, 0.3, randf_range(-6, 6), CELL_COIN)

func confetti_rain(center: Vector3, n := 90) -> void:
	for k in n:
		var o := Vector3(randf_range(-5, 5), randf_range(4, 8), randf_range(-4, 4))
		p(false, center + o, Vector3(randf_range(-1, 1), randf_range(-1.5, 0.5), randf_range(-1, 1)), CONFETTI_COLORS[randi() % 6], 0.18, randf_range(2.0, 3.2), 1.2, 1.0, 0.6, randf_range(-10, 10), CELL_CONFETTI, 0.0, randf() * 0.8)

func sparkle_ring(pos: Vector3, col: Color, r := 1.0) -> void:
	for k in 14:
		var a := TAU * k / 14.0
		var o := Vector3(cos(a), 0, sin(a)) * r
		p(false, pos + o + Vector3(0, 0.2, 0), o * 1.2 + Vector3(0, 2.5, 0), col.lerp(Color.WHITE, 0.25), 0.28, 0.5, 3.0, 0.2, 1.0, 4.0, CELL_SPARK)

func number(pos: Vector3, text: String, col: Color, big := false) -> void:
	var l := labels[_li]
	_li = (_li + 1) % labels.size()
	l.text = text
	l.modulate = col
	l.outline_modulate = Color(0.12, 0.08, 0.2, 1.0)
	l.font_size = 150 if big else 100
	l.position = pos
	l.visible = true
	label_t[labels.find(l)] = 1.0
	label_v[labels.find(l)] = Vector3(randf_range(-0.3, 0.3), 2.2, 0)
