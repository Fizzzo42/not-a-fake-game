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
var home_coin_chip: Control
var hud_coin_chip: Control
var res_coin_chip: Control
var _auto_next: Tween
var home_active := false
var show_daily_force := false

func _init(m) -> void:
	main = m
	layer = 10

func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_aa()
	root.theme = K.make_theme()
	add_child(root)
	get_window().size_changed.connect(func():
		var before := K.aa
		_update_aa()
		if before != K.aa:
			root.theme = K.make_theme())

func _update_aa() -> void:
	var ws := Vector2(get_window().size)
	K.aa = minf(ws.x / 720.0, ws.y / 1280.0) >= 0.5

func _clear() -> void:
	_update_aa()
	home_active = false
	if main and main.world and main.world.city:
		main.world.city.set_labels(false)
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
	# panels drop in with an under-damped spring (overshoot + settle), like an iOS sheet
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.55, 0.55)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.12)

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
	home_active = true
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]: top.add_theme_constant_override("margin_" + s, 20)
	top.add_theme_constant_override("margin_top", 22)
	screen.add_child(top)
	var bar := K.hbox(10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(bar)
	var pchip := K.chip("crown", str(Game.player().name))
	bar.add_child(pchip)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; bar.add_child(sp)
	bar.add_child(K.chip("star", str(Game.total_stars())))
	var cchip := K.chip("coin", str(Game.coins()))
	home_coin_chip = cchip
	bar.add_child(cchip)
	var hint := K.label("Drag to explore  -  tap a building", 28, Color.WHITE, Color("2b2140"), 10)
	hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 104
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hint)
	if int(Game.progress().streak) >= 2:
		var stl := K.label("WIN STREAK x%d  -  coins x%.2f" % [int(Game.progress().streak), Game.streak_mult()], 30, Color("ffe14d"), Color("2b2140"), 10)
		stl.set_anchors_preset(Control.PRESET_TOP_WIDE)
		stl.offset_top = 146
		stl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(stl)
	# bottom: always one tap to play
	var next := _next_level()
	var bm := MarginContainer.new()
	bm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.add_theme_constant_override("margin_bottom", 30)
	screen.add_child(bm)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.add_child(cc)
	var v := K.vbox(12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.custom_minimum_size = Vector2(600, 0)
	cc.add_child(v)
	v.add_child(_unlock_bar())
	var lv := Levels.get_level(next)
	var play := K.button("PLAY  %d" % next, "GreenButton", Vector2(0, 140), 72, "play")
	play.pressed.connect(func(): Sfx.play("go"); main.start_level(next))
	v.add_child(play)
	var nl := K.label(str(lv.name), 30, Color.WHITE, Color("2b2140"), 10)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var pulse := play.create_tween().set_loops()
	play.pivot_offset = Vector2(300, 70)
	pulse.tween_property(play, "scale", Vector2(1.05, 0.96), 0.45).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	_slide_up(v)
	# building info + notification badges
	var c = main.world.city
	if c:
		c.set_info("hq", "LEVEL %d" % next, false)
		c.set_info("tower", "%d/%d stars" % [Game.total_stars(), Levels.count() * 3], false)
		c.set_info("gym", "upgrades", _can_afford_any())
		c.set_info("armory", "weapons", _weapon_affordable())
		c.set_info("vault", "daily gift!" if Game.daily_available() else "chest %d/%d" % [int(Game.progress().chest), Game.CHEST_EVERY], Game.daily_available())
		c.set_info("wardrobe", "hats & colours", false)
		c.set_info("settings", "", false)

func _weapon_affordable() -> bool:
	var owned: Array = Game.progress().get("weapons", [])
	for w in Defs.WEAPONS:
		if owned.has(w.id): continue
		if Game.total_stars() >= int(w.get("stars", 0)) and Game.coins() >= int(w.get("cost", 0)):
			return true
	return false

## A building in the hub was tapped.
func on_building(action: String) -> void:
	if not home_active: return
	match action:
		"play":
			Sfx.play("go")
			main.start_level(_next_level())
		"map": show_map(_next_level())
		"armory": show_upgrades(true)
		"gym": show_upgrades(false)
		"wardrobe": show_create(false)
		"settings": show_settings(true)
		"vault": show_vault()

## Treasure vault: daily gift when available, otherwise chest progress.
func show_vault() -> void:
	if Game.daily_available():
		show_daily()
		return
	var o := _new_overlay(0.5)
	var v := K.centered_panel(o, 560)
	v.add_child(K.label("TREASURE VAULT", 56, Color("ffcf3f"), Color("2b2140"), 14))
	var ch := int(Game.progress().chest)
	v.add_child(K.label("Win %d more level%s to open the next chest!" % [Game.CHEST_EVERY - ch, "" if Game.CHEST_EVERY - ch == 1 else "s"], 28, Color("6f6790")))
	var pips := K.hbox(10)
	for k in Game.CHEST_EVERY:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(110, 40)
		pc.add_theme_stylebox_override("panel", K._sb(Color("ffc21a") if k < ch else Color("e2e6f5"), Color("e09a1f") if k < ch else Color("c9cfe3"), 5, 14))
		pips.add_child(pc)
	v.add_child(pips)
	v.add_child(K.label("Daily gift: come back tomorrow", 26, Color("6f6790")))
	var b := K.button("OK", "GreenButton", Vector2(0, 100), 44)
	b.pressed.connect(_close_overlay)
	v.add_child(b)
	_pop_in(v.get_parent().get_parent())

func _slide_up(c: Control) -> void:
	c.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(c): return
	var y0 := c.position.y
	c.position.y = y0 + 220
	c.modulate.a = 1.0
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:y", y0, 0.55)

func _badge(c: Control) -> void:
	var d := K.label("!", 30, Color.WHITE, Color("b02a3a"), 8)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", K._sb(Color("ff4d5e"), Color("b02a3a"), 3, 20))
	pc.add_child(d)
	pc.position = Vector2(92, -10)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pc)
	var tw := pc.create_tween().set_loops()
	tw.tween_property(pc, "position:y", -18.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pc, "position:y", -10.0, 0.35).set_trans(Tween.TRANS_SINE)

func _can_afford_any() -> bool:
	for u in Defs.UPGRADES:
		var l := Game.upgrade_level(u.id)
		if l < int(u.max) and Game.coins() >= Defs.upgrade_cost(u, l): return true
	return false

## "Next unlock" progress bar (stars -> weapon / hat)
func _unlock_bar() -> Control:
	var nu := Game.next_unlock()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", K._sb(Color(1, 1, 1, 0.92), Color("c9c3e6"), 5, 22, 6))
	var h := K.hbox(10)
	card.add_child(h)
	if nu.is_empty():
		h.add_child(K.label("Everything unlocked - you legend!", 28))
		return card
	h.add_child(K.icon_rect(nu.icon, 58))
	var v := K.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var l := K.label("Next: %s" % nu.name, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(l)
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 22)
	pb.max_value = float(nu.stars)
	pb.value = 0.0
	pb.add_theme_stylebox_override("fill", K._sb(Color("ffc21a"), Color("e09a1f"), 3, 11))
	pb.add_theme_stylebox_override("background", K._sb(Color("e2e6f5"), Color("e2e6f5"), 0, 11))
	v.add_child(pb)
	pb.create_tween().tween_property(pb, "value", float(Game.total_stars()), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	h.add_child(K.icon_rect("star", 40))
	h.add_child(K.label("%d/%d" % [Game.total_stars(), int(nu.stars)], 28))
	return card

func show_daily() -> void:
	if (not Game.daily_available() and not show_daily_force) or overlay != null: return
	var o := _new_overlay(0.5)
	var v := K.centered_panel(o, 560)
	v.add_child(K.label("DAILY GIFT!", 64, Color("ffcf3f"), Color("2b2140"), 16))
	var streak := int(Game.progress().daily_streak)
	v.add_child(K.label("Come back every day for bigger gifts", 26, Color("6f6790")))
	var chest := K.icon_rect("coin", 160)
	v.add_child(chest)
	chest.pivot_offset = Vector2(80, 80)
	var tw := chest.create_tween().set_loops()
	tw.tween_property(chest, "rotation", 0.12, 0.25)
	tw.tween_property(chest, "rotation", -0.12, 0.25)
	var b := K.button("CLAIM", "GreenButton", Vector2(0, 120), 54, "coin")
	v.add_child(b)
	b.pressed.connect(func():
		var n := Game.claim_daily()
		Sfx.play("chest")
		Game.haptic(60)
		var from := chest.get_global_rect().get_center()
		_close_overlay()
		fly_coins(from, home_coin_chip, mini(18, 6 + n / 40), n)
		main.world.fx.confetti_rain(Vector3(0, 0, -2), 40))
	_pop_in(v.get_parent().get_parent())

## Coins fly from a screen point into a coin chip, which counts up and pulses.
func fly_coins(from: Vector2, chip: Control, count: int, amount: int) -> void:
	if chip == null or not is_instance_valid(chip): return
	var lab: Label = chip.find_child("L", true, false)
	var start_val := int(lab.text) if lab and lab.text.is_valid_int() else Game.coins() - amount
	var target := chip.get_global_rect().position + Vector2(36, chip.size.y * 0.5)
	for i in count:
		var c := K.icon_rect("coin", 54)
		c.position = from - Vector2(27, 27)
		root.add_child(c)
		var mid := from + Vector2(randf_range(-160, 160), randf_range(-160, 40))
		# tween lives on the chip: if the screen (and chip) is freed mid-flight, the tween dies with it
		var tw := chip.create_tween()
		chip.tree_exiting.connect(c.queue_free, CONNECT_ONE_SHOT)
		tw.tween_interval(0.035 * i)
		tw.tween_property(c, "position", mid - Vector2(27, 27), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", target - Vector2(27, 27), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var k := i
		tw.tween_callback(func():
			if is_instance_valid(c): c.queue_free()
			Sfx.play("coin", 1.0 + 0.04 * k)
			if true:
				chip.pivot_offset = chip.size * 0.5
				chip.scale = Vector2(1.18, 1.18)
				chip.create_tween().tween_property(chip, "scale", Vector2.ONE, 0.12)
				if lab: lab.text = str(start_val + int(round(float(amount) * float(k + 1) / float(count))))
		)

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
	var scroll := BounceScroll.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 120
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
			scroll.scroll_to(focus_ctrl.position.y + focus_ctrl.node_y(idx) - 500)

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
	var h := _top_bar(show_home, "Armory" if weapons_tab else "Training Gym")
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
	var scroll := BounceScroll.new()
	scroll.custom_minimum_size = Vector2(660, 900)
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

## Single-line label that shrinks with "..." instead of forcing its container wider than the screen.
func _fit(l: Label) -> void:
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = 10
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _wrap(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 10
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _card_shell(ic: String) -> Array:
	var card := PanelContainer.new()
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 14)
	card.add_child(m)
	var h := K.hbox(14)
	m.add_child(h)
	h.add_child(K.icon_rect(ic, 84))
	var v := K.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	return [card, h, v]

func _upgrade_card(u: Dictionary) -> Control:
	var parts := _card_shell(u.icon)
	var lvl := Game.upgrade_level(u.id)
	var t := K.label("%s  Lv %d/%d" % [u.name, lvl, u.max], 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fit(t)
	var d := K.label(u.desc, 24, Color("6f6790"))
	_wrap(d)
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
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parts[1].add_child(b)
	return parts[0]

func _weapon_card(w: Dictionary) -> Control:
	var parts := _card_shell("w_" + w.id)
	var t := K.label(str(w.name), 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fit(t)
	var d := K.label("Damage x%.2f  -  %s" % [w.mult, w.desc], 23, Color("6f6790"))
	_wrap(d)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parts[2].add_child(t); parts[2].add_child(d)
	var b: Button
	if Game.progress().weapon == w.id:
		b = K.button("EQUIPPED", "WhiteButton", Vector2(176, 84), 24)
		b.disabled = true
	elif Game.owns_weapon(w.id):
		b = K.button("EQUIP", "BlueButton", Vector2(176, 84), 30)
		b.pressed.connect(func(): Game.equip_weapon(w.id); main.refresh_look(); show_upgrades(true))
	elif Game.total_stars() < int(w.stars):
		b = K.button("%d" % w.stars, "WhiteButton", Vector2(176, 84), 30, "star")
		b.disabled = true
		var l := K.label("Needs %d stars" % w.stars, 22, Color("c2507a"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		parts[2].add_child(l)
	else:
		b = K.button(str(w.cost), "GreenButton", Vector2(176, 84), 30, "coin")
		b.disabled = Game.coins() < int(w.cost)
		b.pressed.connect(func():
			if Game.buy_weapon(w):
				Sfx.play("upgrade")
				main.refresh_look()
				show_upgrades(true))
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	hud_coin_chip = cchip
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
	hud_drag = K.label("<   HOLD & DRAG TO GO!   >", 50, Color.WHITE, Color("2b2140"), 16)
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
	var o := _new_overlay(0.3)
	# top coin chip (fly target)
	var tm := MarginContainer.new()
	tm.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tm.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tm.add_theme_constant_override("margin_top", 22); tm.add_theme_constant_override("margin_right", 20)
	o.add_child(tm)
	var total := coins_won + int(res.get("bonus", 0))
	res_coin_chip = K.chip("coin", str(Game.coins() - total - int(res.get("chest", {}).get("coins", 0))))
	tm.add_child(res_coin_chip)
	var v := K.centered_panel(o, 640)
	var near := false
	if not won:
		near = (sim.boss.get("active", false) and float(sim.boss.hp) < float(sim.boss.max) * 0.35) or sim.d > sim.length * 0.8
	var ttl := "VICTORY!" if won else ("SO CLOSE!" if near else "SQUAD DEFEATED")
	var title := K.label(ttl, 76 if won else 60, Color("ffcf3f") if won else Color("ff5d6c"), Color("2b2140"), 18)
	v.add_child(title)
	title.pivot_offset = Vector2(300, 40)
	title.scale = Vector2(0.3, 0.3)
	title.create_tween().tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var stars := sim.stars()
	var sh := K.hbox(10)
	var star_nodes := []
	for k in 3:
		var st := K.icon_rect("star_empty", 120 if k != 1 else 140)
		sh.add_child(st)
		star_nodes.append(st)
	v.add_child(sh)
	if won:
		var sl := K.label("Survivors: %d" % sim.troops, 40)
		v.add_child(sl)
		if res.get("new_best", false):
			var nb := K.label("NEW BEST!", 34, Color("3a9a4c"))
			v.add_child(nb)
			var tw := nb.create_tween().set_loops()
			tw.tween_property(nb, "modulate", Color(1.4, 1.4, 1.0), 0.3)
			tw.tween_property(nb, "modulate", Color.WHITE, 0.3)
		if stars < 3:
			var need := int(lv.s2) if stars < 2 else int(lv.s3)
			v.add_child(K.label("%d more soldiers for the next star!" % maxi(1, need - sim.troops), 26, Color("6f6790")))
	else:
		var msg := "The boss was almost down!" if near else str(lv.get("hint", "Try different gates!"))
		var tip := K.label(msg, 30, Color("6f6790"))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(560, 0)
		v.add_child(tip)
	# coins row with count-up + streak multiplier badge
	var ch := K.hbox(8)
	var ci := K.icon_rect("coin", 60)
	ch.add_child(ci)
	var cl := K.label("+0", 52, Color("e09a1f"))
	ch.add_child(cl)
	if float(res.get("mult", 1.0)) > 1.01:
		var mb := K.label("STREAK x%.2f" % float(res.mult), 26, Color.WHITE, Color("b02a3a"), 8)
		ch.add_child(mb)
		mb.pivot_offset = Vector2(80, 16)
		var tw2 := mb.create_tween().set_loops()
		tw2.tween_property(mb, "scale", Vector2(1.12, 1.12), 0.3)
		tw2.tween_property(mb, "scale", Vector2.ONE, 0.3)
	v.add_child(ch)
	var ctw := cl.create_tween()
	ctw.tween_interval(0.3)
	ctw.tween_method(func(x: float): cl.text = "+%d" % int(x), 0.0, float(total), 0.7)
	ctw.tween_callback(func(): fly_coins(ci.get_global_rect().get_center(), res_coin_chip, mini(14, 4 + total / 25), total))
	# chest progress
	if won:
		var chest: Dictionary = res.get("chest", {})
		var cp := K.hbox(8)
		cp.add_child(K.label("Chest", 26, Color("6f6790")))
		var prog := Game.CHEST_EVERY if not chest.is_empty() else int(res.get("chest_progress", 0))
		for k in Game.CHEST_EVERY:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(70, 18)
			pip.color = Color("ffc21a") if k < prog else Color("e2e6f5")
			cp.add_child(pip)
		v.add_child(cp)
		if not chest.is_empty():
			var txt := "+%d coins" % int(chest.coins)
			if chest.get("jackpot", false): txt = "JACKPOT! " + txt
			if chest.has("upgrade"): txt += "  +  free %s level!" % chest.upgrade
			var cb := K.label("CHEST: " + txt, 30, Color("8a3fd1"))
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.custom_minimum_size = Vector2(560, 0)
			cb.modulate.a = 0.0
			v.add_child(cb)
			var t3 := cb.create_tween()
			t3.tween_interval(1.6)
			t3.tween_callback(func(): Sfx.play("chest"); Game.haptic(60); fly_coins(cb.get_global_rect().get_center(), res_coin_chip, 12, int(chest.coins)))
			t3.tween_property(cb, "modulate:a", 1.0, 0.2)
	# one-tap upgrades right here (no menu hopping)
	var uh := K.hbox(10)
	for uid in ["squad", "power", "rate"]:
		uh.add_child(_quick_upgrade(uid))
	v.add_child(uh)
	# unlock progress (stars just earned animate in)
	v.add_child(_unlock_bar())
	# main action: NEXT auto-advances unless the player touches anything
	var bh := K.hbox(12)
	var main_btn: Button
	if won and lv.id < Levels.count():
		main_btn = K.button("NEXT", "GreenButton", Vector2(0, 130), 60, "play")
		main_btn.pressed.connect(func(): _cancel_auto(); Sfx.play("go"); main.start_level(lv.id + 1))
	else:
		main_btn = K.button("RETRY", "GreenButton", Vector2(0, 130), 60, "play")
		main_btn.pressed.connect(func(): _cancel_auto(); Sfx.play("go"); main.start_level(lv.id))
	main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(main_btn)
	var small := K.vbox(8)
	if won:
		var rb := K.button("", "WhiteButton", Vector2(120, 61), 26, "back")
		rb.tooltip_text = "Retry"
		rb.pressed.connect(func(): _cancel_auto(); main.start_level(lv.id))
		small.add_child(rb)
	var hb := K.button("", "WhiteButton", Vector2(120, 61 if won else 130), 26, "star")
	hb.pressed.connect(func(): _cancel_auto(); show_home())
	small.add_child(hb)
	bh.add_child(small)
	v.add_child(bh)
	main_btn.pivot_offset = Vector2(220, 65)
	var pulse := main_btn.create_tween().set_loops()
	pulse.tween_property(main_btn, "scale", Vector2(1.05, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(main_btn, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	_pop_in(v.get_parent().get_parent())
	if won and lv.id < Levels.count():
		var base_text := main_btn.text
		_auto_next = screen.create_tween()
		for sec in [5, 4, 3, 2, 1]:
			_auto_next.tween_callback(func(): if is_instance_valid(main_btn): main_btn.text = "%s  (%d)" % [base_text, sec])
			_auto_next.tween_interval(1.0)
		_auto_next.tween_callback(func(): if is_instance_valid(main_btn) and main.state == "result": main.start_level(lv.id + 1))
	for k in stars:
		var tw := screen.create_tween()
		tw.tween_interval(0.45 + 0.4 * k)
		tw.tween_callback(func():
			if not is_instance_valid(star_nodes[k]): return
			star_nodes[k].texture = K.icon("star")
			star_nodes[k].pivot_offset = star_nodes[k].custom_minimum_size * 0.5
			star_nodes[k].scale = Vector2(2.2, 2.2)
			star_nodes[k].rotation = -0.6
			var st2: Tween = star_nodes[k].create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			st2.tween_property(star_nodes[k], "scale", Vector2.ONE, 0.35)
			st2.tween_property(star_nodes[k], "rotation", 0.0, 0.35)
			main.world.add_shake(0.15)
			Sfx.play("star", 1.0 + 0.15 * k)
			Game.haptic(25))

func _cancel_auto() -> void:
	if _auto_next and _auto_next.is_valid():
		_auto_next.kill()
	_auto_next = null

func _input(e: InputEvent) -> void:
	# any touch on the result screen stops the NEXT countdown (player wants to look / upgrade)
	if _auto_next and (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		var keep := _auto_next
		_cancel_auto()
		if keep: pass

func _quick_upgrade(uid: String) -> Control:
	var u: Dictionary = {}
	for x in Defs.UPGRADES:
		if x.id == uid: u = x
	var lvl := Game.upgrade_level(uid)
	var maxed := lvl >= int(u.max)
	var cost := 0 if maxed else Defs.upgrade_cost(u, lvl)
	var b := K.button("", "BlueButton" if not maxed and Game.coins() >= cost else "WhiteButton", Vector2(196, 118), 26)
	var vv := K.vbox(0)
	vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vv.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(vv)
	var hh := K.hbox(4)
	hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(K.icon_rect(u.icon, 44))
	hh.add_child(K.label("Lv%d" % lvl, 26, Color.WHITE, Color("2b2140"), 8))
	vv.add_child(hh)
	var cl := K.label("MAX" if maxed else "%d" % cost, 28, Color("fff27a"), Color("2b2140"), 8)
	vv.add_child(cl)
	b.disabled = maxed
	b.pressed.connect(func():
		if Game.buy_upgrade(u):
			Sfx.play("upgrade")
			Game.haptic(30)
			main.world.fx.sparkle_ring(Vector3(main.world.squad_x, 0, main.world.squad_front + 1.0), Color("5fd36a"), 1.4)
			var nl := Game.upgrade_level(uid)
			hh.get_child(1).text = "Lv%d" % nl
			if res_coin_chip and is_instance_valid(res_coin_chip):
				res_coin_chip.find_child("L", true, false).text = str(Game.coins())
			if nl >= int(u.max):
				cl.text = "MAX"; b.disabled = true
			else:
				cl.text = "%d" % Defs.upgrade_cost(u, nl)
			b.pivot_offset = b.size * 0.5
			b.scale = Vector2(1.2, 1.2)
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		else:
			Sfx.play("gate_bad", 1.4)
			var tw := b.create_tween()
			for i in 3:
				tw.tween_property(b, "position:x", b.position.x + 8, 0.04)
				tw.tween_property(b, "position:x", b.position.x - 8, 0.04)
			tw.tween_property(b, "position:x", b.position.x, 0.04))
	return b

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
