extends Node

const SOUNDS := ["plant", "harvest", "merge", "coin", "order", "levelup", "error"]
const SETTINGS_PATH := "user://settings.json"

var streams := {}
var players: Array[AudioStreamPlayer] = []
var sound_on := true
var volume := 0.8


func _ready() -> void:
	load_settings()
	for n in SOUNDS:
		var path := "res://sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	_apply_volume()


func _apply_volume() -> void:
	for p in players:
		p.volume_db = linear_to_db(maxf(volume, 0.0001))


func set_sound_on(value: bool) -> void:
	sound_on = value
	save_settings()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	save_settings()


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"sound_on": sound_on, "volume": volume}))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		sound_on = bool(parsed.get("sound_on", true))
		volume = clampf(float(parsed.get("volume", 0.8)), 0.0, 1.0)


func play(sound_name: String) -> void:
	if not sound_on or volume <= 0.0:
		return
	if not streams.has(sound_name):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[sound_name]
			p.play()
			return


func float_text(host: Control, txt: String, pos: Vector2, col: Color, font_size := 28) -> void:
	var l := Label.new()
	l.text = txt
	l.top_level = true
	l.z_index = 100
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	host.add_child(l)
	l.position = pos - Vector2(40, 30)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func burst(host: Control, pos: Vector2, col: Color) -> void:
	var p := CPUParticles2D.new()
	p.top_level = true
	p.z_index = 90
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 180.0
	p.gravity = Vector2(0, 320)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = col
	host.add_child(p)
	p.position = pos
	host.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
