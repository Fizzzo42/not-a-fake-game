class_name UiKit
extends RefCounted
## Theme + small widget helpers (rounded chunky buttons, cards, outlined labels).

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const INK := Color("2b2140")

static func icon(name: String) -> Texture2D:
	return load("res://assets/icons/%s.png" % name)

## Godot's AA feather on rounded StyleBoxes leaves full-height hairlines when the UI is drawn very small
## (landscape phones scale the 720x1280 canvas to ~0.3x) -> AA only when the UI scale is big enough.
static var aa := true

static func _sb(bg: Color, border: Color, bottom := 8, radius := 26, shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_bottom = bottom
	s.set_corner_radius_all(radius)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10
	s.content_margin_bottom = 10 + bottom * 0.5
	s.anti_aliasing = aa
	if shadow > 0:
		s.shadow_color = Color(0.1, 0.05, 0.25, 0.25)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.5)
	return s

static func _button_styles(t: Theme, type: String, bg: Color, border: Color, fg: Color, outline: Color) -> void:
	if type != "Button":
		t.set_type_variation(type, "Button")
	t.set_stylebox("normal", type, _sb(bg, border))
	t.set_stylebox("hover", type, _sb(bg.lightened(0.1), border))
	var p := _sb(bg.darkened(0.06), border, 2)
	p.content_margin_top = 16
	t.set_stylebox("pressed", type, p)
	t.set_stylebox("disabled", type, _sb(Color("cfd3e0"), Color("a9aec2")))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, type, fg)
	t.set_color("font_disabled_color", type, Color("8a8fa3"))
	t.set_color("font_outline_color", type, outline)
	t.set_constant("outline_size", type, 8 if outline.a > 0 else 0)
	t.set_constant("h_separation", type, 10)
	t.set_constant("icon_max_width", type, 52)

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 32
	_button_styles(t, "Button", Color("ffcf3f"), Color("d4931c"), Color("5a3510"), Color(0, 0, 0, 0))
	_button_styles(t, "BlueButton", Color("4aa3ff"), Color("2c6fc4"), Color.WHITE, Color("1d4e8f"))
	_button_styles(t, "GreenButton", Color("5fd36a"), Color("379347"), Color.WHITE, Color("246b33"))
	_button_styles(t, "PinkButton", Color("ff7ab8"), Color("cf4d8c"), Color.WHITE, Color("8f2d5d"))
	_button_styles(t, "WhiteButton", Color("ffffff"), Color("c9cfe3"), INK, Color(0, 0, 0, 0))
	_button_styles(t, "RedButton", Color("ff5d6c"), Color("c23a4a"), Color.WHITE, Color("7f1f2b"))
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", _sb(Color("ffffff"), Color("d8def0"), 10, 34, 14))
	var card := _sb(Color("f4f6ff"), Color("d8def0"), 6, 24)
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", card)
	var le := _sb(Color("f4f6ff"), Color("b9c2dd"), 4, 18)
	le.border_width_left = 3; le.border_width_right = 3; le.border_width_top = 3
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le)
	t.set_color("font_color", "LineEdit", INK)
	t.set_font_size("font_size", "LineEdit", 38)
	var track := _sb(Color("dfe4f5"), Color("dfe4f5"), 0, 10)
	track.content_margin_top = 8; track.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", track)
	var fill := _sb(Color("4aa3ff"), Color("4aa3ff"), 0, 10)
	fill.content_margin_top = 8; fill.content_margin_bottom = 8
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", INK)
	t.set_color("font_pressed_color", "CheckButton", INK)
	t.set_color("font_hover_pressed_color", "CheckButton", INK)
	t.set_color("font_focus_color", "CheckButton", INK)
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	var sbg := StyleBoxFlat.new(); sbg.bg_color = Color(1, 1, 1, 0.5); sbg.set_corner_radius_all(6)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("grabber", "VScrollBar", sbg)
	return t

static func label(text: String, size := 32, col := INK, outline := Color(0, 0, 0, 0), osize := 10) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline.a > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", osize)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

static func button(text: String, variation := "", size := Vector2(0, 86), font := 34, ic := "") -> Button:
	var b := Button.new()
	b.text = text
	if variation != "":
		b.theme_type_variation = variation
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font)
	b.focus_mode = Control.FOCUS_NONE
	if ic != "":
		b.icon = icon(ic)
		b.expand_icon = false
	b.pressed.connect(func(): Sfx.play("tap", randf_range(0.95, 1.1)))
	# squash on press, under-damped spring back on release (jelly button)
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(1.07, 0.84), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 1.08), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	return b

static func icon_rect(name: String, size := 48) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h

static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func chip(ic: String, text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _sb(Color(1, 1, 1, 0.92), Color("c9cfe3"), 5, 30)
	s.content_margin_left = 10; s.content_margin_right = 18; s.content_margin_top = 4; s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var h := hbox(6)
	h.add_child(icon_rect(ic, 44))
	var l := label(text, 32)
	l.name = "L"
	h.add_child(l)
	p.add_child(h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func centered_panel(parent: Control, width := 640.0) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	cc.add_child(p)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 26)
	p.add_child(m)
	var v := vbox(16)
	m.add_child(v)
	return v

static func dim(parent: Control, a := 0.45) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.08, 0.05, 0.2, a)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(c)
	return c
