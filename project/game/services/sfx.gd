extends Node
## Audio autoload: pooled SFX players with per-sound rate limiting + crossfading music.

const SOUNDS := ["shoot0", "shoot1", "shoot2", "hit", "pop", "lose_troop", "gate_good", "gate_bad", "gate_power", "gate_tick",
	"explode", "explode_big", "coin", "boss_roar", "stomp", "click", "upgrade", "star", "win", "lose", "whoosh",
	"chest", "combo", "unlock", "go", "tap", "boss_hit"]
const MIN_GAP := {"coin_": 0.0, "boss_hit": 0.09, "combo": 0.1, "shoot": 0.07, "hit": 0.05, "pop": 0.045, "gate_tick": 0.06, "lose_troop": 0.08, "coin": 0.05}
const VOL := {"shoot": -9.0, "hit": -12.0, "pop": -6.0, "gate_tick": -8.0, "click": -4.0, "lose_troop": -4.0}

var streams := {}
var pool: Array[AudioStreamPlayer] = []
var last_play := {}
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var current_music := ""
var _pi := 0
var _mtw: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for s in SOUNDS:
		streams[s] = load("res://audio/%s.wav" % s)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	music_a = AudioStreamPlayer.new(); music_a.bus = "Music"; add_child(music_a)
	music_b = AudioStreamPlayer.new(); music_b.bus = "Music"; add_child(music_b)

func set_volumes(music: float, sfx: float) -> void:
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi >= 0:
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(music, 0.0001)))
		AudioServer.set_bus_mute(mi, music <= 0.001)
	if si >= 0:
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(sfx, 0.0001)))
		AudioServer.set_bus_mute(si, sfx <= 0.001)

func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	var key := name
	if name == "shoot":
		name = "shoot%d" % (randi() % 3)
	var now := Time.get_ticks_msec() / 1000.0
	if MIN_GAP.has(key) and now - float(last_play.get(key, -1.0)) < MIN_GAP[key]:
		return
	last_play[key] = now
	var st = streams.get(name)
	if st == null:
		return
	var p := pool[_pi]
	_pi = (_pi + 1) % pool.size()
	p.stream = st
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.volume_db = vol_db + float(VOL.get(key, 0.0))
	p.play()

func music(name: String) -> void:
	if name == current_music:
		return
	current_music = name
	var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % name)
	st.loop = true
	var old := music_a
	music_a = music_b
	music_b = old
	music_a.stream = st
	music_a.volume_db = -30.0
	music_a.play()
	if _mtw and _mtw.is_valid():
		_mtw.kill()
	var tw := create_tween().set_parallel(true)
	_mtw = tw
	tw.tween_property(music_a, "volume_db", 0.0, 0.8)
	tw.tween_property(music_b, "volume_db", -40.0, 0.8)
	var fading := music_b
	tw.chain().tween_callback(func() -> void:
		if fading != music_a:
			fading.stop())
