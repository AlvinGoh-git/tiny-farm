class_name SettingsPanel
extends ColorRect

var panel: PanelContainer
var sound_check: CheckButton
var volume_slider: HSlider
var reset_button: Button
var reset_armed := false
var reset_token := 0


func _ready() -> void:
	color = Color(0, 0, 0, 0.65)
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a2d34")
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	v.add_child(title)

	sound_check = CheckButton.new()
	sound_check.text = "Sound effects"
	sound_check.add_theme_font_size_override("font_size", 20)
	sound_check.toggled.connect(_on_sound_toggled)
	v.add_child(sound_check)

	var vol_label := Label.new()
	vol_label.text = "Volume"
	vol_label.add_theme_font_size_override("font_size", 18)
	v.add_child(vol_label)

	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.custom_minimum_size = Vector2(0, 36)
	volume_slider.value_changed.connect(_on_volume_changed)
	volume_slider.drag_ended.connect(_on_volume_drag_ended)
	v.add_child(volume_slider)

	reset_button = Button.new()
	reset_button.custom_minimum_size = Vector2(0, 50)
	reset_button.add_theme_font_size_override("font_size", 18)
	reset_button.pressed.connect(_on_reset_pressed)
	v.add_child(reset_button)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(0, 50)
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.pressed.connect(close)
	v.add_child(close_button)

	_disarm_reset()


func open() -> void:
	sound_check.set_pressed_no_signal(Fx.sound_on)
	volume_slider.set_value_no_signal(Fx.volume)
	_disarm_reset()
	panel.custom_minimum_size = Vector2(minf(360.0, size.x - 48.0), 0)
	visible = true


func close() -> void:
	_disarm_reset()
	visible = false


func _on_sound_toggled(on: bool) -> void:
	Fx.set_sound_on(on)
	if on:
		Fx.play("coin")


func _on_volume_changed(value: float) -> void:
	Fx.set_volume(value)


func _on_volume_drag_ended(_changed: bool) -> void:
	Fx.play("coin")


func _disarm_reset() -> void:
	reset_armed = false
	reset_token += 1
	reset_button.text = "Reset progress"
	UiUtil.set_color(reset_button, Color("4a4f58"))


func _on_reset_pressed() -> void:
	if not reset_armed:
		reset_armed = true
		reset_token += 1
		var my_token := reset_token
		reset_button.text = "Tap again to confirm"
		UiUtil.set_color(reset_button, Color("b3261e"))
		get_tree().create_timer(3.0).timeout.connect(func():
			if reset_armed and my_token == reset_token:
				_disarm_reset())
		return
	GameState.reset_all()
	close()
