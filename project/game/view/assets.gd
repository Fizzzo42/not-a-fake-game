class_name Assets
extends RefCounted
## Loads Blender meshes once and hands out shared materials (one shader, a handful of material variants)
## so that the whole game renders with very few distinct materials -> few state changes / draw calls.

const TOON := preload("res://game/view/toon.gdshader")
const PALETTES := {
	"meadow": preload("res://assets/tex/palette_meadow.png"),
	"candy": preload("res://assets/tex/palette_candy.png"),
	"snow": preload("res://assets/tex/palette_snow.png"),
}
static var _meshes := {}
static var _mats := {}

static func mesh(name: String) -> Mesh:
	if _meshes.has(name):
		return _meshes[name]
	var scene: PackedScene = load("res://assets/models/%s.glb" % name)
	var root := scene.instantiate()
	var m: Mesh = _find_mesh(root)
	root.free()
	_meshes[name] = m
	return m

static func _find_mesh(n: Node) -> Mesh:
	if n is MeshInstance3D:
		return n.mesh
	for c in n.get_children():
		var m := _find_mesh(c)
		if m: return m
	return null

static func set_world_palette(pal: String) -> void:
	RenderingServer.global_shader_parameter_set("g_palette", PALETTES[pal])

## kind: "env" (no AO), "prop" (tall AO), "char" (small AO), "mm" (multimesh, per-instance tint)
static func mat(kind: String, tint := Color.WHITE, unique := false) -> ShaderMaterial:
	var key := kind + tint.to_html()
	if not unique and _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	match kind:
		"env":
			m.set_shader_parameter("rim_strength", 0.0)
		"prop":
			m.set_shader_parameter("ao_height", 1.4)
			m.set_shader_parameter("rim_strength", 0.15)
		"char":
			m.set_shader_parameter("ao_height", 0.35)
		"mm":
			m.set_shader_parameter("ao_height", 0.35)
			m.set_shader_parameter("use_instance", 1.0)
		"mm_prop":
			m.set_shader_parameter("ao_height", 1.4)
			m.set_shader_parameter("rim_strength", 0.15)
	if not unique:
		_mats[key] = m
	return m
