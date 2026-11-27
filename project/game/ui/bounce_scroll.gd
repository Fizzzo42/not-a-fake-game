class_name BounceScroll
extends Control
## iOS-style vertical scroller: 1:1 finger drag, rubber-band overscroll, flick momentum, spring-back.
## Drop-in for ScrollContainer: add ONE child (the content); taps on buttons inside still work, drags don't fire them.

var content: Control
var scroll := 0.0          # raw scroll offset (can go past the edges while dragging -> rubber band)
var vel := 0.0
var pressing := false
var dragging := false
var press_y := 0.0
var last_y := 0.0
var hist: Array = []
const SLOP := 14.0

func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS

func _ready() -> void:
	for c in get_children():
		if c is Control:
			content = c
	if content:
		content.size.x = size.x
	resized.connect(func(): if content: content.size.x = size.x)
	set_process(true)
	set_process_input(true)

func max_scroll() -> float:
	if content == null: return 0.0
	return maxf(0.0, content.get_combined_minimum_size().y - size.y)

func scroll_to(y: float) -> void:
	scroll = maxf(0.0, y)   # clamped later by the spring once the content has been laid out
	vel = 0.0

func shown() -> float:
	return Spring.rubber_clamp(scroll, 0.0, max_scroll(), maxf(size.y, 1.0))

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or content == null:
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if get_global_rect().has_point(e.position) and e.pressed:
				vel += (-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * 900.0
			return
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		if e.pressed:
			if get_global_rect().has_point(e.position):
				pressing = true
				dragging = false
				press_y = e.position.y
				last_y = e.position.y
				vel = 0.0
				hist = [[_now(), scroll]]
		elif pressing:
			pressing = false
			if dragging:
				dragging = false
				if hist.size() >= 2 and _now() - float(hist[-1][0]) < 0.08:
					var a: Array = hist[0]; var b: Array = hist[-1]
					vel = clampf((float(b[1]) - float(a[1])) / maxf(0.016, float(b[0]) - float(a[0])), -6000.0, 6000.0)
				# a drag must not click whatever button it started on: move the release off-screen
				e.position = Vector2(-99999, -99999)
				e.global_position = e.position
	elif e is InputEventMouseMotion and pressing:
		var y: float = e.position.y
		if not dragging and absf(y - press_y) > SLOP:
			dragging = true
			last_y = y
		if dragging:
			var dy := y - last_y
			last_y = y
			# past the edges the finger moves the raw offset, which is displayed through the rubber band
			scroll -= dy
			hist.append([_now(), scroll])
			while hist.size() > 2 and _now() - float(hist[0][0]) > 0.1:
				hist.pop_front()
			e.position = Vector2(-99999, -99999)
			e.global_position = e.position

func _top_hit(p: Vector2) -> bool:
	# ignore presses that land on an overlay drawn above us
	var vp := get_viewport()
	var hovered := vp.gui_get_hovered_control()
	return hovered == null or hovered == self or is_ancestor_of(hovered)

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _notification(what: int) -> void:
	# the content may be added after we enter the tree (e.g. scroll added to a live screen first)
	if what == NOTIFICATION_CHILD_ORDER_CHANGED:
		content = null
		for c in get_children():
			if c is Control:
				content = c
		if content:
			content.size.x = size.x

func _process(dt: float) -> void:
	if content == null: return
	if absf(content.size.x - size.x) > 0.5:
		content.size.x = size.x
	content.size.y = maxf(content.get_combined_minimum_size().y, size.y)
	if not dragging:
		var ms := max_scroll()
		scroll += vel * dt
		vel = Spring.decay(vel, dt, 0.06)
		var cl := clampf(scroll, 0.0, ms)
		if cl != scroll:
			vel = Spring.decay(vel, dt, 1e-7)
			var r := Spring.step(scroll, vel, cl, 12.0, 1.0, dt)
			scroll = r[0]; vel = r[1]
			if absf(scroll - cl) < 0.3 and absf(vel) < 5.0:
				scroll = cl; vel = 0.0
		if absf(vel) < 2.0: vel = 0.0
	content.position = Vector2(0, -shown())
