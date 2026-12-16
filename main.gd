extends Control

const COLS := 5
const GAP := 8
const MARGIN := 24
const CROP_COLORS := [Color("e8c547"), Color("f08a24"), Color("6bbf59")]

@onready var label: Label = $Label
@onready var grid: GridContainer = $Grid

var plot_slots: Array[Slot] = []
var board_slots: Array[Slot] = []
var crop_buttons: Array[Button] = []
var board_grid: GridContainer
var sell_slot: Slot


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
		var s := Slot.new()
		s.kind = Slot.Kind.PLOT
		s.index = i
		s.tapped.connect(_on_plot_tapped)
		grid.add_child(s)
		plot_slots.append(s)

	board_grid = GridContainer.new()
	board_grid.columns = COLS
	board_grid.add_theme_constant_override("h_separation", GAP)
	board_grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(board_grid)
	for i in GameState.BOARD_SIZE:
		var s := Slot.new()
		s.kind = Slot.Kind.BOARD
		s.index = i
		s.dropped_on.connect(_on_drop)
		board_grid.add_child(s)
		board_slots.append(s)

	sell_slot = Slot.new()
	sell_slot.kind = Slot.Kind.SELL
	sell_slot.dropped_on.connect(_on_drop)
	box.add_child(sell_slot)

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


func _layout() -> void:
	var vp := get_viewport_rect().size
	var tw := floorf((vp.x - MARGIN * 2 - GAP * (COLS - 1)) / COLS)
	var th := minf(tw, floorf((vp.y - 200.0) / 8.8))
	th = maxf(th, 30.0)
	for s in plot_slots:
		s.custom_minimum_size = Vector2(tw, th)
	for s in board_slots:
		s.custom_minimum_size = Vector2(tw, th)
	sell_slot.custom_minimum_size = Vector2(0, th * 0.8)


func _pop(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(1.25, 1.25)
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hint(msg: String) -> void:
	label.text = msg
	get_tree().create_timer(1.2).timeout.connect(func(): _refresh_coins(GameState.coins))


func _set_color(b: Button, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color.WHITE)


func _on_crop_pressed(c: int) -> void:
	GameState.selected_crop = c
	_refresh_crops()


func _on_plot_tapped(s: Slot) -> void:
	var st := GameState.plot_state(s.index)
	if st == "ready" and GameState.first_empty_slot() == -1:
		_hint("Board full! Merge or sell first")
		return
	GameState.tap_plot(s.index)
	if st != "growing":
		_pop(s)
	_refresh_grid()


func _on_drop(from: int, to_slot: Slot) -> void:
	if to_slot.kind == Slot.Kind.SELL:
		GameState.sell_at(from)
		_pop(to_slot)
		return
	var result := GameState.drop_on_board(from, to_slot.index)
	if result == "merge":
		_pop(board_slots[to_slot.index])
	elif result == "need_more":
		_hint("Need %d matching items" % GameState.MERGE_COUNT)


func _refresh_coins(value: int) -> void:
	label.text = "Coins: %d" % value


func _refresh_crops() -> void:
	for c in crop_buttons.size():
		var crop_name: String = GameState.CROPS[c]["name"]
		var secs: int = GameState.CROPS[c]["grow"]
		crop_buttons[c].text = "%s %ds" % [crop_name, secs]
		var shade := 0.0 if c == GameState.selected_crop else 0.55
		_set_color(crop_buttons[c], CROP_COLORS[c].darkened(shade))


func _refresh_grid() -> void:
	for i in plot_slots.size():
		var s := plot_slots[i]
		match GameState.plot_state(i):
			"empty":
				s.crop = -1
				s.is_ready = false
				s.progress = 0.0
				s.caption = "Plant"
			"growing":
				s.crop = GameState.plot_crop[i]
				s.is_ready = false
				var total: int = GameState.grow_time(i)
				s.progress = 1.0 - float(GameState.seconds_left(i)) / float(total)
				s.caption = "%ds" % GameState.seconds_left(i)
			"ready":
				s.crop = GameState.plot_crop[i]
				s.is_ready = true
				s.progress = 1.0
				s.caption = ""
		s.queue_redraw()


func _refresh_board() -> void:
	for i in board_slots.size():
		var s := board_slots[i]
		var code: int = GameState.board[i]
		if code == 0:
			s.crop = -1
		else:
			s.crop = GameState.item_crop(code)
			s.level = GameState.item_level(code)
		s.queue_redraw()
