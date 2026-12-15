extends Control

const COLS := 5
const GAP := 8
const MARGIN := 24

@onready var label: Label = $Label
@onready var grid: GridContainer = $Grid

var tiles: Array[Button] = []
var board_tiles: Array[Button] = []
var crop_buttons: Array[Button] = []
var board_grid: GridContainer
var mode_button: Button
var sell_mode := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = MARGIN
	box.offset_right = -MARGIN
	box.offset_top = 16
	box.add_theme_constant_override("separation", 10)

	label.reparent(box)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 36)

	var crop_row := HBoxContainer.new()
	crop_row.add_theme_constant_override("separation", GAP)
	box.add_child(crop_row)
	for c in GameState.CROPS.size():
		var cb := Button.new()
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(_on_crop_pressed.bind(c))
		crop_row.add_child(cb)
		crop_buttons.append(cb)

	grid.reparent(box)
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	for i in GameState.PLOT_COUNT:
		var b := Button.new()
		b.pressed.connect(_on_tile_pressed.bind(i))
		grid.add_child(b)
		tiles.append(b)

	board_grid = GridContainer.new()
	board_grid.columns = COLS
	board_grid.add_theme_constant_override("h_separation", GAP)
	board_grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(board_grid)
	for i in GameState.BOARD_SIZE:
		var b := Button.new()
		b.pressed.connect(_on_board_pressed.bind(i))
		board_grid.add_child(b)
		board_tiles.append(b)

	mode_button = Button.new()
	mode_button.pressed.connect(_on_mode_pressed)
	box.add_child(mode_button)

	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_refresh_grid)
	add_child(t)

	GameState.coins_changed.connect(_refresh_coins)
	GameState.board_changed.connect(_refresh_board)
	get_viewport().size_changed.connect(_layout)

	_layout()
	_refresh_coins(GameState.coins)
	_refresh_crops()
	_refresh_grid()
	_refresh_board()
	_refresh_mode()


func _layout() -> void:
	var vw := get_viewport_rect().size.x
	var tile := floorf((vw - MARGIN * 2 - GAP * (COLS - 1)) / COLS)
	for b in tiles:
		b.custom_minimum_size = Vector2(tile, tile * 0.7)
	for b in board_tiles:
		b.custom_minimum_size = Vector2(tile, tile * 0.7)


func _on_crop_pressed(c: int) -> void:
	GameState.selected_crop = c
	_refresh_crops()


func _on_tile_pressed(i: int) -> void:
	GameState.tap_plot(i)
	_refresh_grid()


func _on_board_pressed(i: int) -> void:
	if sell_mode:
		GameState.sell_at(i)
	else:
		GameState.merge_at(i)


func _on_mode_pressed() -> void:
	sell_mode = not sell_mode
	_refresh_mode()


func _refresh_coins(value: int) -> void:
	label.text = "Coins: %d" % value


func _refresh_crops() -> void:
	for c in crop_buttons.size():
		var crop_name: String = GameState.CROPS[c]["name"]
		var secs: int = GameState.CROPS[c]["grow"]
		var text := "%s %ds" % [crop_name, secs]
		if c == GameState.selected_crop:
			text = "[ %s ]" % text
		crop_buttons[c].text = text


func _refresh_mode() -> void:
	if sell_mode:
		mode_button.text = "Mode: SELL (tap item to sell)"
	else:
		mode_button.text = "Mode: MERGE (tap item, need 3 same)"


func _refresh_grid() -> void:
	for i in tiles.size():
		match GameState.plot_state(i):
			"empty":
				tiles[i].text = "Plant"
			"growing":
				tiles[i].text = "%ds" % GameState.seconds_left(i)
			"ready":
				tiles[i].text = "Harvest"


func _refresh_board() -> void:
	for i in board_tiles.size():
		var code: int = GameState.board[i]
		if code == 0:
			board_tiles[i].text = ""
		else:
			var crop_name: String = GameState.CROPS[GameState.item_crop(code)]["name"]
			board_tiles[i].text = "%s\nL%d" % [crop_name, GameState.item_level(code)]
