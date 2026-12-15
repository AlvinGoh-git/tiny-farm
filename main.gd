extends Control

@onready var label: Label = $Label
@onready var grid: GridContainer = $Grid

var tiles: Array[Button] = []


func _ready() -> void:
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.position = Vector2(20, 30)
	label.add_theme_font_size_override("font_size", 40)
	grid.set_anchors_preset(Control.PRESET_TOP_LEFT)
	grid.position = Vector2(20, 120)
	GameState.coins_changed.connect(_refresh_coins)
	grid.columns = 5
	for i in GameState.PLOT_COUNT:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 96)
		b.pressed.connect(_on_tile_pressed.bind(i))
		grid.add_child(b)
		tiles.append(b)
	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_refresh_grid)
	add_child(t)
	_refresh_coins(GameState.coins)
	_refresh_grid()


func _on_tile_pressed(i: int) -> void:
	GameState.tap_plot(i)
	_refresh_grid()


func _refresh_coins(value: int) -> void:
	label.text = "Coins: %d" % value


func _refresh_grid() -> void:
	for i in tiles.size():
		match GameState.plot_state(i):
			"empty":
				tiles[i].text = "Plant"
			"growing":
				tiles[i].text = "%ds" % GameState.seconds_left(i)
			"ready":
				tiles[i].text = "Harvest"
