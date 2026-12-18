class_name Hud
extends VBoxContainer

signal settings_requested

var label: Label
var xp_bar: ProgressBar


func _ready() -> void:
	add_theme_constant_override("separation", 10)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UiUtil.GAP)
	add_child(top)

	label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	top.add_child(label)

	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.custom_minimum_size = Vector2(0, 40)
	settings_button.add_theme_font_size_override("font_size", 16)
	settings_button.pressed.connect(func(): settings_requested.emit())
	top.add_child(settings_button)

	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(0, 12)
	add_child(xp_bar)

	GameState.coins_changed.connect(_on_coins)
	GameState.xp_changed.connect(refresh)
	GameState.upgrades_changed.connect(refresh)
	refresh()


func _on_coins(_value: int) -> void:
	refresh()


func refresh() -> void:
	label.text = "Lv %d   Coins: %d" % [GameState.player_level, GameState.coins]
	xp_bar.max_value = GameState.xp_needed()
	xp_bar.value = GameState.xp


func show_hint(msg: String) -> void:
	Fx.play("error")
	label.text = msg
	get_tree().create_timer(1.2).timeout.connect(refresh)
