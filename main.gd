extends Control

const COLS := 5
const GAP := 8
const MARGIN := 24

@onready var label: Label = $Label
@onready var grid: GridContainer = $Grid

var tiles: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 40)

	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)

	GameState.coins_changed.connect(_refresh_coins)
	for i in GameState.PLOT_COUNT:
		var b := Button.new()
		b.pressed.connect(_on_tile_pressed.bind(i))
		grid.add_child(b)
		tiles.append(b)

	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_refresh_grid)
	add_child(t)

	get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh_coins(GameState.coins)
	_refresh_grid()


func _layout() -> void:
	var vw := get_viewport_rect().size.x
	var tile := floorf((vw - MARGIN * 2 - GAP * (COLS - 1)) / COLS)
	for b in tiles:
		b.custom_minimum_size = Vector2(tile, tile)
	grid.size = Vector2.ZERO
	grid.position = Vector2(MARGIN, 120)
	label.position = Vector2(0, 30)
	label.size = Vector2(vw, 60)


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
