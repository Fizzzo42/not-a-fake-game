class_name GameUI
extends CanvasLayer
## All 2D screens: player creation, home, level map, upgrades/weapons, HUD, results, pause, settings.

const K = preload("res://game/ui/ui_kit.gd")
const NAMES_A := ["Captain", "Sgt.", "Major", "Private", "General", "Corporal", "Admiral", "Chief"]
const NAMES_B := ["Pickles", "Muffin", "Noodle", "Biscuit", "Waffles", "Sprout", "Pudding", "Bean", "Mochi", "Turnip", "Nugget", "Sprinkles"]

var main
var root: Control
var screen: Control
var overlay: Control
# hud refs
var hud_level: Label
var hud_prog: ProgressBar
var hud_boss: Control
var hud_boss_bar: ProgressBar
var hud_tip: PanelContainer
var hud_tip_label: Label
var hud_tip_t := 0.0
var hud_drag: Control
var hud_fps: Label
var hud_coins: Label
var _fps_t := 0.0
# create screen state
var c_name: LineEdit
var c_color := 0
var c_hat := 0
var c_hat_label: Label
var c_lock_label: Label
var c_swatches: Array = []
var c_go: Button

func _init(m) -> void:
	main = m
	layer = 10

func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = K.make_theme()
	add_child(root)

func _clear() -> void:
	if screen: screen.queue_free()
	if overlay: overlay.queue_free()
	overlay = null
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(screen)

func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null

func _new_overlay(a := 0.45) -> Control:
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)
	K.dim(overlay, a)
	return overlay

func _pop_in(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.85, 0.85)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.28)
	tw.tween_property(c, "modulate:a", 1.0, 0.15)

func _top_bar(back_cb: Callable, title: String) -> HBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for s in ["left", "right"]: m.add_theme_constant_override("margin_" + s, 20)
	m.add_theme_constant_override("margin_top", 22)
	screen.add_child(m)
	var h := K.hbox(14)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	m.add_child(h)
	if back_cb.is_valid():
		var b := K.button("", "WhiteButton", Vector2(86, 80), 30, "back")
		b.pressed.connect(back_cb)
		h.add_child(b)
	var t := K.label(title, 46, Color.WHITE, Color("2b2140"), 14)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(t)
	return h

# ============================================================ CREATE / EDIT COMMANDER
func show_create(first: bool) -> void:
	_clear()
	main.set_cam("create")
	var p: Dictionary = Game.player()
	c_color = int(p.color)
	c_hat = 0
	for i in Defs.HATS.size():
		if Defs.HATS[i].id == p.hat: c_hat = i
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_top", 40)
	screen.add_child(top)
	var tv := K.vbox(0)
	top.add_child(tv)
	tv.add_child(K.label("Create your Commander" if first else "Your Commander", 54, Color.WHITE, Color("2b2140"), 16))
	if first:
		tv.add_child(K.label("Your squad will follow you anywhere!", 30, Color.WHITE, Color("2b2140"), 10))
	var bottom := MarginContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("margin_bottom", 24)
	bottom.add_theme_constant_override("margin_left", 18)
	bottom.add_theme_constant_override("margin_right", 18)
	screen.add_child(bottom)
	var cc := CenterContainer.new()
	bottom.add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(660, 0)
	cc.add_child(panel)
	var mm := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]: mm.add_theme_constant_override("margin_" + s, 24)
	panel.add_child(mm)
	var v := K.vbox(14)
	mm.add_child(v)
	# name
	var nh := K.hbox(10)
	c_name = LineEdit.new()
	c_name.placeholder_text = "Commander name"
	c_name.max_length = 16
	c_name.text = str(p.name) if str(p.name) != "" else _random_name()
	c_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_name.custom_minimum_size = Vector2(0, 80)
	c_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_name.text_changed.connect(func(_t): _create_validate())
	nh.add_child(c_name)
	var dice := K.button("Random", "BlueButton", Vector2(170, 80), 28)
	dice.pressed.connect(func(): c_name.text = _random_name(); _create_validate())
	nh.add_child(dice)
	v.add_child(nh)
	# colours
	var ch := K.hbox(10)
	c_swatches.clear()
	for i in Defs.SQUAD_COLORS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick_color.bind(i))
		ch.add_child(b)
		c_swatches.append(b)
	v.add_child(ch)
	# hat
	var hh := K.hbox(10)
	var prev := K.button("<", "WhiteButton", Vector2(86, 80), 40)
	prev.pressed.connect(func(): _pick_hat(c_hat - 1))
	var nxt := K.button(">", "WhiteButton", Vector2(86, 80), 40)
	nxt.pressed.connect(func(): _pick_hat(c_hat + 1))
	var hv := K.vbox(0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_hat_label = K.label("", 36)
	c_lock_label = K.label("", 24, Color("8a7fa8"))
	hv.add_child(c_hat_label)
	hv.add_child(c_lock_label)
	hh.add_child(prev); hh.add_child(hv); hh.add_child(nxt)
	v.add_child(hh)
	c_go = K.button("LET'S GO!" if first else "SAVE", "GreenButton", Vector2(0, 104), 46)
	c_go.pressed.connect(func():
		Game.set_profile(c_name.text, c_color, Defs.HATS[c_hat].id)
		Sfx.play("upgrade")
		main.refresh_look()
		show_home())
	v.add_child(c_go)
	if not first:
		var cancel := K.button("Cancel", "WhiteButton", Vector2(0, 70), 30)
		cancel.pressed.connect(func(): main.refresh_look(); show_home())
		v.add_child(cancel)
	_pick_color(c_color)
	_pick_hat(c_hat)
	_pop_in(panel)

func _random_name() -> String:
	return "%s %s" % [NAMES_A[randi() % NAMES_A.size()], NAMES_B[randi() % NAMES_B.size()]]

func _pick_color(i: int) -> void:
	c_color = i
	for k in c_swatches.size():
		var s := StyleBoxFlat.new()
		s.bg_color = Defs.SQUAD_COLORS[k]
		s.set_corner_radius_all(32)
		s.set_border_width_all(7 if k == i else 3)
		s.border_color = Color("2b2140") if k == i else Color(1, 1, 1, 0.8)
		s.anti_aliasing = true
		for st in ["normal", "hover", "pressed", "focus"]:
			c_swatches[k].add_theme_stylebox_override(st, s)
	_preview()

func _pick_hat(i: int) -> void:
	c_hat = wrapi(i, 0, Defs.HATS.size())
	var h: Dictionary = Defs.HATS[c_hat]
	c_hat_label.text = h.name
	var locked := Game.total_stars() < int(h.stars)
	c_lock_label.text = ("Locked - collect %d stars" % h.stars) if locked else "Hat %d / %d" % [c_hat + 1, Defs.HATS.size()]
	_preview()
	_create_validate()

func _create_validate() -> void:
	if c_go:
		var locked := Game.total_stars() < int(Defs.HATS[c_hat].stars)
		c_go.disabled = locked or c_name.text.strip_edges() == ""

func _preview() -> void:
	main.preview_look(Defs.SQUAD_COLORS[c_color], Defs.HATS[c_hat].id)

# ============================================================ HOME
func show_home() -> void:
	_clear()
	main.go_menu()
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for s in ["left", "right"]: top.add_theme_constant_override("margin_" + s, 20)
	top.add_theme_constant_override("margin_top", 22)
	screen.add_child(top)
	var bar := K.hbox(10)
	top.add_child(bar)
	var pchip := K.chip("crown", str(Game.player().name))
	bar.add_child(pchip)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(sp)
	bar.add_child(K.chip("star", str(Game.total_stars())))
	var cchip := K.chip("coin", str(Game.coins()))
	bar.add_child(cchip)
	var gear := K.button("", "WhiteButton", Vector2(80, 76), 30, "gear")
	gear.pressed.connect(func(): show_settings(true))
	bar.add_child(gear)
	# title
	var tm := MarginContainer.new()
	tm.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tm.add_theme_constant_override("margin_top", 130)
	screen.add_child(tm)
	var tv := K.vbox(-14)
	tm.add_child(tv)
	var words := Game.title().to_upper().split(" ")
	var line1 := " ".join(words.slice(0, 2)) if words.size() > 2 else Game.title().to_upper()
	var line2 := " ".join(words.slice(2)) if words.size() > 2 else ""
	var t1 := K.label(line1, 92, Color("ffe14d"), Color("2b2140"), 26)
	var t2 := K.label(line2, 120, Color.WHITE, Color("2b2140"), 30)
	tv.add_child(t1)
	if line2 != "": tv.add_child(t2)
	tv.add_child(K.label("finally, the game from the ads", 32, Color.WHITE, Color("2b2140"), 10))
	for t in [t1, t2]:
		t.pivot_offset = Vector2(360, 60)
		var tw: Tween = t.create_tween().set_loops()
		tw.tween_property(t, "rotation", 0.035, 1.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(t, "rotation", -0.035, 1.2).set_trans(Tween.TRANS_SINE)
	# buttons
	var bm := MarginContainer.new()
	bm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bm.add_theme_constant_override("margin_bottom", 40)
	screen.add_child(bm)
	var cc := CenterContainer.new()
	bm.add_child(cc)
	var v := K.vbox(16)
	v.custom_minimum_size = Vector2(560, 0)
	cc.add_child(v)
	var next := _next_level()
	var play := K.button("PLAY  -  LEVEL %d" % next, "", Vector2(0, 130), 52, "play")
	play.pressed.connect(func(): show_map(next))
	v.add_child(play)
	var pulse := play.create_tween().set_loops()
	play.pivot_offset = Vector2(280, 65)
	pulse.tween_property(play, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	var h := K.hbox(16)
	var up := K.button("UPGRADES", "BlueButton", Vector2(272, 96), 34)
	up.pressed.connect(func(): show_upgrades(false))
	var cm := K.button("COMMANDER", "PinkButton", Vector2(272, 96), 34)
	cm.pressed.connect(func(): show_create(false))
	h.add_child(up); h.add_child(cm)
	v.add_child(h)

func _next_level() -> int:
	for i in range(1, Levels.count() + 1):
		if int(Game.level_info(i).stars) == 0:
			return i
	return Levels.count()

# ============================================================ MAP
func show_map(focus := 0) -> void:
	_clear()
	main.go_menu()
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.3, 0.35)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var h := _top_bar(show_home, "Levels")
	h.add_child(K.chip("star", "%d/%d" % [Game.total_stars(), Levels.count() * 3]))
	h.add_child(K.chip("coin", str(Game.coins())))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 120
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(scroll)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cc)
	var v := K.vbox(10)
	cc.add_child(v)
	var focus_ctrl: Control = null
	var levels := Levels.all()
	for w in Defs.WORLDS.size():
		var wd: Dictionary = Defs.WORLDS[w]
		var banner := PanelContainer.new()
		var sb := K._sb(Color(wd.sky_top).darkened(0.1), Color(wd.sky_top).darkened(0.35), 8, 30, 8)
		banner.add_theme_stylebox_override("panel", sb)
		banner.custom_minimum_size = Vector2(620, 0)
		var bl := K.label("World %d: %s" % [w + 1, wd.name], 40, Color.WHITE, Color("2b2140"), 12)
		banner.add_child(bl)
		v.add_child(banner)
		var path := MapPath.new()
		var ids := []
		for lv in levels:
			if int(lv.world) == w: ids.append(int(lv.id))
		path.setup(ids, self)
		v.add_child(path)
		if focus > 0 and ids.has(focus):
			focus_ctrl = path
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, 80); v.add_child(pad)
	if focus_ctrl:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(scroll) and is_instance_valid(focus_ctrl):
			var idx: int = focus_ctrl.ids.find(focus)
			scroll.scroll_vertical = int(focus_ctrl.position.y + focus_ctrl.node_y(idx) - 500)

func show_level_popup(id: int) -> void:
	var o := _new_overlay()
	var lv := Levels.get_level(id)
	var info := Game.level_info(id)
	var v := K.centered_panel(o, 600)
	v.add_child(K.label("Level %d" % id, 30, Color("8a7fa8")))
	v.add_child(K.label(lv.name, 56, Color("2b2140")))
	v.add_child(K.label(Defs.WORLDS[lv.world].name, 26, Color("8a7fa8")))
	var sh := K.hbox(8)
	for k in 3:
		sh.add_child(K.icon_rect("star" if k < int(info.stars) else "star_empty", 70))
	v.add_child(sh)
	for row in [[1, "Defeat the boss"], [2, "Finish with %d+ soldiers" % int(lv.s2)], [3, "Finish with %d+ soldiers" % int(lv.s3)]]:
		var h := K.hbox(10)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		for k in row[0]: h.add_child(K.icon_rect("star", 34))
		var l := K.label(row[1], 28)
		h.add_child(l)
		var card := PanelContainer.new()
		card.theme_type_variation = "Card"
		card.add_child(h)
		v.add_child(card)
	if int(info.best) > 0:
		v.add_child(K.label("Best: %d soldiers" % int(info.best), 28, Color("3a9a4c")))
	var play := K.button("PLAY", "GreenButton", Vector2(0, 110), 50, "play")
	play.pressed.connect(func(): main.start_level(id))
	v.add_child(play)
	var close := K.button("Close", "WhiteButton", Vector2(0, 70), 30)
	close.pressed.connect(_close_overlay)
	v.add_child(close)
	_pop_in(v.get_parent().get_parent())

# ============================================================ UPGRADES
func show_upgrades(weapons_tab: bool) -> void:
	_clear()
	main.go_menu()
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.3, 0.45)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var h := _top_bar(show_home, "Armory")
	h.add_child(K.chip("star", str(Game.total_stars())))
	h.add_child(K.chip("coin", str(Game.coins())))
	var body := MarginContainer.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 120
	screen.add_child(body)
	var cc := CenterContainer.new()
	body.add_child(cc)
	var outer := K.vbox(12)
	outer.custom_minimum_size = Vector2(660, 0)
	cc.add_child(outer)
	var tabs := K.hbox(12)
	var t1 := K.button("Upgrades", "" if not weapons_tab else "WhiteButton", Vector2(320, 80), 34)
	var t2 := K.button("Weapons", "" if weapons_tab else "WhiteButton", Vector2(320, 80), 34)
	t1.pressed.connect(func(): show_upgrades(false))
	t2.pressed.connect(func(): show_upgrades(true))
	tabs.add_child(t1); tabs.add_child(t2)
	outer.add_child(tabs)
	var st := Game.run_stats()
	var sum := K.label("Start %d soldiers  -  Damage x%.2f  -  Fire rate x%.2f" % [st.start, st.dmg, st.rate], 25, Color.WHITE, Color("2b2140"), 8)
	outer.add_child(sum)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(660, 900)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var list := K.vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if not weapons_tab:
		for u in Defs.UPGRADES:
			list.add_child(_upgrade_card(u))
	else:
		for w in Defs.WEAPONS:
			list.add_child(_weapon_card(w))

func _card_shell(ic: String) -> Array:
	var card := PanelContainer.new()
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 14)
	card.add_child(m)
	var h := K.hbox(14)
	m.add_child(h)
	h.add_child(K.icon_rect(ic, 96))
	var v := K.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	return [card, h, v]

func _upgrade_card(u: Dictionary) -> Control:
	var parts := _card_shell(u.icon)
	var lvl := Game.upgrade_level(u.id)
	var t := K.label("%s  Lv %d/%d" % [u.name, lvl, u.max], 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var d := K.label(u.desc, 24, Color("6f6790"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parts[2].add_child(t); parts[2].add_child(d)
	var pips := ProgressBar.new()
	pips.max_value = u.max
	pips.value = lvl
	pips.show_percentage = false
	pips.custom_minimum_size = Vector2(0, 14)
	var fill := K._sb(Color("5fd36a"), Color("5fd36a"), 0, 7)
	var bgp := K._sb(Color("e2e6f5"), Color("e2e6f5"), 0, 7)
	pips.add_theme_stylebox_override("fill", fill)
	pips.add_theme_stylebox_override("background", bgp)
	parts[2].add_child(pips)
	var b: Button
	if lvl >= int(u.max):
		b = K.button("MAX", "WhiteButton", Vector2(170, 84), 32)
		b.disabled = true
	else:
		var cost := Defs.upgrade_cost(u, lvl)
		b = K.button(str(cost), "GreenButton", Vector2(170, 84), 32, "coin")
		b.disabled = Game.coins() < cost
		b.pressed.connect(func():
			if Game.buy_upgrade(u):
				Sfx.play("upgrade")
				Game.haptic(30)
				show_upgrades(false))
	parts[1].add_child(b)
	return parts[0]

func _weapon_card(w: Dictionary) -> Control:
	var parts := _card_shell("w_" + w.id)
	var t := K.label("%s  (dmg x%.2f)" % [w.name, w.mult], 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var d := K.label(w.desc, 24, Color("6f6790"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parts[2].add_child(t); parts[2].add_child(d)
	var b: Button
	if Game.progress().weapon == w.id:
		b = K.button("EQUIPPED", "WhiteButton", Vector2(200, 84), 28)
		b.disabled = true
	elif Game.owns_weapon(w.id):
		b = K.button("EQUIP", "BlueButton", Vector2(200, 84), 30)
		b.pressed.connect(func(): Game.equip_weapon(w.id); main.refresh_look(); show_upgrades(true))
	elif Game.total_stars() < int(w.stars):
		b = K.button("%d" % w.stars, "WhiteButton", Vector2(200, 84), 30, "star")
		b.disabled = true
		var l := K.label("Needs %d stars" % w.stars, 22, Color("c2507a"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		parts[2].add_child(l)
	else:
		b = K.button(str(w.cost), "GreenButton", Vector2(200, 84), 30, "coin")
		b.disabled = Game.coins() < int(w.cost)
		b.pressed.connect(func():
			if Game.buy_weapon(w):
				Sfx.play("upgrade")
				main.refresh_look()
				show_upgrades(true))
	parts[1].add_child(b)
	return parts[0]

# ============================================================ HUD
func show_hud(lv: Dictionary) -> void:
	_clear()
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for s in ["left", "right"]: top.add_theme_constant_override("margin_" + s, 18)
	top.add_theme_constant_override("margin_top", 18)
	screen.add_child(top)
	var tv := K.vbox(8)
	top.add_child(tv)
	var bar := K.hbox(12)
	tv.add_child(bar)
	var pb := K.button("", "WhiteButton", Vector2(80, 76), 30, "pause")
	pb.pressed.connect(main.pause_game)
	bar.add_child(pb)
	hud_level = K.label("%d. %s" % [lv.id, lv.name], 38, Color.WHITE, Color("2b2140"), 12)
	hud_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(hud_level)
	var cchip := K.chip("coin", str(Game.coins()))
	hud_coins = cchip.find_child("L", true, false)
	bar.add_child(cchip)
	hud_prog = ProgressBar.new()
	hud_prog.show_percentage = false
	hud_prog.custom_minimum_size = Vector2(0, 16)
	hud_prog.max_value = 1.0
	hud_prog.add_theme_stylebox_override("fill", K._sb(Color("ffe14d"), Color("ffe14d"), 0, 8))
	hud_prog.add_theme_stylebox_override("background", K._sb(Color(0.1, 0.1, 0.3, 0.35), Color(0, 0, 0, 0), 0, 8))
	tv.add_child(hud_prog)
	hud_boss = K.vbox(2)
	hud_boss.visible = false
	var bl := K.label("GRUMBLEBOT", 34, Color("ffdddd"), Color("5a0f1f"), 10)
	hud_boss.add_child(bl)
	hud_boss_bar = ProgressBar.new()
	hud_boss_bar.show_percentage = false
	hud_boss_bar.custom_minimum_size = Vector2(0, 30)
	hud_boss_bar.max_value = 1.0
	hud_boss_bar.value = 1.0
	hud_boss_bar.add_theme_stylebox_override("fill", K._sb(Color("ff4d5e"), Color("b02a3a"), 4, 12))
	hud_boss_bar.add_theme_stylebox_override("background", K._sb(Color(0.15, 0.05, 0.1, 0.6), Color(0, 0, 0, 0), 0, 12))
	hud_boss.add_child(hud_boss_bar)
	tv.add_child(hud_boss)
	# tip bubble
	var tc := CenterContainer.new()
	tc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tc.offset_top = 250
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(tc)
	hud_tip = PanelContainer.new()
	hud_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tip_sb := K._sb(Color(1, 1, 1, 0.95), Color("ffcf3f"), 8, 30, 10)
	tip_sb.content_margin_left = 30; tip_sb.content_margin_right = 30
	hud_tip.add_theme_stylebox_override("panel", tip_sb)
	hud_tip_label = K.label("", 34)
	hud_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_tip_label.custom_minimum_size = Vector2(520, 0)
	hud_tip.add_child(hud_tip_label)
	hud_tip.visible = false
	tc.add_child(hud_tip)
	# drag hint
	var dc := CenterContainer.new()
	dc.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dc.offset_top = -300
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dc)
	hud_drag = K.label("<   DRAG TO RUN & STEER   >", 44, Color.WHITE, Color("2b2140"), 14)
	dc.add_child(hud_drag)
	var tw := hud_drag.create_tween().set_loops()
	tw.tween_property(hud_drag, "modulate:a", 0.45, 0.6)
	tw.tween_property(hud_drag, "modulate:a", 1.0, 0.6)
	hud_fps = K.label("", 22, Color.WHITE, Color.BLACK, 6)
	hud_fps.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hud_fps.position = Vector2(12, -40)
	hud_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_fps.visible = bool(Game.settings().show_fps)
	screen.add_child(hud_fps)

func hide_drag_hint() -> void:
	if hud_drag and is_instance_valid(hud_drag):
		hud_drag.visible = false

func show_tip(text: String, t := 2.8) -> void:
	if not hud_tip or not is_instance_valid(hud_tip): return
	hud_tip_label.text = text
	hud_tip.visible = true
	hud_tip_t = t
	hud_tip.pivot_offset = hud_tip.size * 0.5
	hud_tip.scale = Vector2(0.7, 0.7)
	hud_tip.create_tween().tween_property(hud_tip, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func boss_bar(show: bool, frac: float) -> void:
	if hud_boss and is_instance_valid(hud_boss):
		hud_boss.visible = show
		hud_boss_bar.value = lerpf(hud_boss_bar.value, frac, 0.3)

func update_hud(dt: float, sim: RunSim) -> void:
	if not hud_prog or not is_instance_valid(hud_prog): return
	if sim:
		hud_prog.value = clampf(sim.d / sim.length, 0.0, 1.0)
	if hud_tip_t > 0.0:
		hud_tip_t -= dt
		if hud_tip_t <= 0.0:
			hud_tip.visible = false
	if hud_fps.visible:
		_fps_t -= dt
		if _fps_t <= 0.0:
			_fps_t = 0.5
			hud_fps.text = "%d fps  %d draws  %d objs  %.1f ms" % [Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0]

func set_hud_coins(n: int) -> void:
	if hud_coins and is_instance_valid(hud_coins):
		hud_coins.text = str(n)

# ============================================================ RESULT
func show_result(won: bool, sim: RunSim, lv: Dictionary, res: Dictionary, coins_won: int) -> void:
	var o := _new_overlay(0.35)
	var v := K.centered_panel(o, 620)
	var title := K.label("VICTORY!" if won else "SQUAD DEFEATED", 70 if won else 56, Color("ffcf3f") if won else Color("ff5d6c"), Color("2b2140"), 18)
	v.add_child(title)
	var stars := sim.stars()
	var sh := K.hbox(10)
	var star_nodes := []
	for k in 3:
		var s := K.icon_rect("star_empty", 120)
		sh.add_child(s)
		star_nodes.append(s)
	v.add_child(sh)
	if won:
		v.add_child(K.label("Survivors: %d" % sim.troops, 40))
		if res.get("new_best", false):
			v.add_child(K.label("NEW BEST!", 32, Color("3a9a4c")))
	else:
		var tip := K.label(str(lv.get("hint", "Try different gates!")), 30, Color("6f6790"))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(540, 0)
		v.add_child(tip)
	var ch := K.hbox(8)
	ch.add_child(K.icon_rect("coin", 54))
	var total := coins_won + int(res.get("bonus", 0))
	ch.add_child(K.label("+%d" % total, 46, Color("e09a1f")))
	if int(res.get("bonus", 0)) > 0:
		ch.add_child(K.label("(incl. %d bonus)" % res.bonus, 24, Color("8a7fa8")))
	v.add_child(ch)
	var bh := K.hbox(12)
	if won and lv.id < Levels.count():
		var nb := K.button("NEXT", "GreenButton", Vector2(0, 100), 44, "play")
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nb.pressed.connect(func(): main.start_level(lv.id + 1))
		v.add_child(nb)
	elif not won:
		var ub := K.button("UPGRADE SQUAD", "BlueButton", Vector2(0, 90), 36)
		ub.pressed.connect(func(): show_upgrades(false))
		v.add_child(ub)
	var rb := K.button("RETRY", "" if won else "GreenButton", Vector2(270, 90), 36)
	rb.pressed.connect(func(): main.start_level(lv.id))
	var mb := K.button("MAP", "WhiteButton", Vector2(270, 90), 36)
	mb.pressed.connect(func(): show_map(lv.id))
	bh.add_child(rb); bh.add_child(mb)
	v.add_child(bh)
	_pop_in(v.get_parent().get_parent())
	for k in stars:
		var tw := create_tween()
		tw.tween_interval(0.45 + 0.35 * k)
		tw.tween_callback(func():
			if not is_instance_valid(star_nodes[k]): return
			star_nodes[k].texture = K.icon("star")
			star_nodes[k].pivot_offset = Vector2(60, 60)
			star_nodes[k].scale = Vector2(1.6, 1.6)
			star_nodes[k].create_tween().tween_property(star_nodes[k], "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Sfx.play("star", 1.0 + 0.12 * k)
			Game.haptic(25))

# ============================================================ PAUSE / SETTINGS
func show_pause() -> void:
	var o := _new_overlay()
	var v := K.centered_panel(o, 520)
	v.add_child(K.label("Paused", 60))
	var r := K.button("RESUME", "GreenButton", Vector2(0, 100), 42, "play")
	r.pressed.connect(main.resume_game)
	v.add_child(r)
	var rs := K.button("RESTART", "", Vector2(0, 86), 34)
	rs.pressed.connect(func(): main.start_level(main.level.id))
	v.add_child(rs)
	var st := K.button("SETTINGS", "BlueButton", Vector2(0, 86), 34)
	st.pressed.connect(func(): show_settings(false))
	v.add_child(st)
	var q := K.button("QUIT TO MAP", "WhiteButton", Vector2(0, 80), 32)
	q.pressed.connect(func(): show_map(main.level.id))
	v.add_child(q)
	_pop_in(v.get_parent().get_parent())

func show_settings(from_home: bool) -> void:
	var o := _new_overlay()
	var v := K.centered_panel(o, 620)
	var s: Dictionary = Game.settings()
	v.add_child(K.label("Settings", 56))
	for pair in [["Music", "music"], ["Sound effects", "sfx"]]:
		var h := K.hbox(14)
		var l := K.label(pair[0], 30)
		l.custom_minimum_size = Vector2(220, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sl := HSlider.new()
		sl.min_value = 0.0; sl.max_value = 1.0; sl.step = 0.05
		sl.value = float(s[pair[1]])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size = Vector2(0, 50)
		var key: String = pair[1]
		sl.value_changed.connect(func(val):
			s[key] = val
			Game.apply_settings())
		h.add_child(l); h.add_child(sl)
		v.add_child(h)
	v.add_child(K.label("Graphics quality", 28, Color("6f6790")))
	var qh := K.hbox(10)
	var names := ["Low", "Medium", "High"]
	for i in 3:
		var b := K.button(names[i], "" if Game.quality() == i else "WhiteButton", Vector2(180, 76), 30)
		b.pressed.connect(func():
			s.quality = i
			Game.apply_settings()
			Game.save()
			show_settings(from_home))
		qh.add_child(b)
	v.add_child(qh)
	for pair in [["Battery saver (30 fps)", "battery"], ["Vibration", "haptics"], ["Show FPS", "show_fps"]]:
		var cb := CheckButton.new()
		cb.text = pair[0]
		cb.button_pressed = bool(s[pair[1]])
		cb.add_theme_font_size_override("font_size", 30)
		cb.focus_mode = Control.FOCUS_NONE
		var key: String = pair[1]
		cb.toggled.connect(func(on):
			s[key] = on
			Game.apply_settings()
			if main.state == "paused" or main.state == "run":
				Game.set_fps_mode(true)
			if hud_fps and is_instance_valid(hud_fps): hud_fps.visible = bool(s.show_fps))
		v.add_child(cb)
	if from_home:
		var reset := K.button("Reset all progress", "RedButton", Vector2(0, 70), 28)
		var armed := [false]
		reset.pressed.connect(func():
			if not armed[0]:
				armed[0] = true
				reset.text = "Tap again to erase everything"
			else:
				Game.reset_all()
				main.refresh_look()
				show_create(true))
		v.add_child(reset)
	var done := K.button("DONE", "GreenButton", Vector2(0, 90), 40)
	done.pressed.connect(func():
		Game.save()
		if from_home:
			_close_overlay()
		else:
			show_pause())
	v.add_child(done)
	var cr := K.label("All art, music and code made for this game. Font: Lilita One (SIL OFL).", 20, Color("8a7fa8"))
	cr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cr.custom_minimum_size = Vector2(560, 0)
	v.add_child(cr)
	_pop_in(v.get_parent().get_parent())
