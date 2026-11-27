class_name MapPath
extends Control
## One world's winding level path: dotted trail + round level buttons with stars.

const STEP := 170.0
var ids: Array = []
var ui
var nodes: Array = []

func setup(level_ids: Array, owner_ui) -> void:
	ids = level_ids
	ui = owner_ui
	custom_minimum_size = Vector2(620, STEP * ids.size() + 40)
	for i in ids.size():
		_make_node(i)

func node_x(i: int) -> float:
	return 310.0 + sin(i * 1.15) * 170.0

func node_y(i: int) -> float:
	return 90.0 + i * STEP

func _make_node(i: int) -> void:
	var id: int = ids[i]
	var unlocked := Game.is_unlocked(id)
	var info := Game.level_info(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(120, 120)
	b.size = Vector2(120, 120)
	b.position = Vector2(node_x(i) - 60, node_y(i) - 60)
	b.focus_mode = Control.FOCUS_NONE
	var col := Color("ffcf3f") if unlocked else Color("c9cdd9")
	if int(info.stars) > 0: col = Color("5fd36a")
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(60)
	s.border_width_bottom = 10
	s.border_color = col.darkened(0.25)
	s.shadow_color = Color(0.1, 0.05, 0.25, 0.3)
	s.shadow_size = 8
	s.anti_aliasing = true
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, s)
	b.text = str(id) if unlocked else ""
	b.add_theme_font_size_override("font_size", 52)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color("2b2140"))
	b.add_theme_constant_override("outline_size", 12)
	if not unlocked:
		b.icon = UiKit.icon("lock")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.disabled = true
	else:
		b.pressed.connect(func(): Sfx.play("click"); ui.show_level_popup(id))
		if int(info.stars) == 0:
			b.pivot_offset = Vector2(60, 60)
			var tw := b.create_tween().set_loops()
			tw.tween_property(b, "scale", Vector2(1.1, 1.1), 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	add_child(b)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 0)
	sh.position = Vector2(node_x(i) - 60, node_y(i) + 50)
	sh.size = Vector2(120, 40)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unlocked:
		for k in 3:
			sh.add_child(UiKit.icon_rect("star" if k < int(info.stars) else "star_empty", 40))
	add_child(sh)
	var name_l := UiKit.label(Levels.get_level(id).name, 26, Color.WHITE, Color("2b2140"), 8)
	var left := node_x(i) > 310.0
	name_l.position = Vector2(node_x(i) + (-290 if left else 75), node_y(i) - 20)
	name_l.size = Vector2(215, 40)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if left else HORIZONTAL_ALIGNMENT_LEFT
	add_child(name_l)

func _draw() -> void:
	for i in ids.size() - 1:
		var a := Vector2(node_x(i), node_y(i))
		var b := Vector2(node_x(i + 1), node_y(i + 1))
		for k in 9:
			var t := (k + 1) / 10.0
			var p := a.lerp(b, t) + Vector2(sin(t * PI) * 30.0 * (1 if i % 2 == 0 else -1), 0)
			draw_circle(p, 9.0, Color(1, 1, 1, 0.85))
