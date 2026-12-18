class_name BoardView
extends VBoxContainer

signal hint_requested(msg: String)

var board_slots: Array[Slot] = []
var sell_slot: Slot


func _ready() -> void:
	add_theme_constant_override("separation", 10)

	var board_grid := GridContainer.new()
	board_grid.columns = UiUtil.COLS
	board_grid.add_theme_constant_override("h_separation", UiUtil.GAP)
	board_grid.add_theme_constant_override("v_separation", UiUtil.GAP)
	add_child(board_grid)
	for i in GameData.board_max:
		var s := Slot.new()
		s.kind = Slot.Kind.BOARD
		s.index = i
		s.dropped_on.connect(_on_drop)
		board_grid.add_child(s)
		board_slots.append(s)

	sell_slot = Slot.new()
	sell_slot.kind = Slot.Kind.SELL
	sell_slot.dropped_on.connect(_on_drop)
	add_child(sell_slot)

	GameState.board_changed.connect(refresh)
	GameState.upgrades_changed.connect(refresh)
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()


func _layout() -> void:
	var ts := UiUtil.tile_size(get_viewport_rect().size)
	for s in board_slots:
		s.custom_minimum_size = ts
	sell_slot.custom_minimum_size = Vector2(0, ts.y * 0.8)


func _on_drop(from: int, to_slot: Slot) -> void:
	var host := UiUtil.host(self)
	if to_slot.kind == Slot.Kind.SELL:
		var gain := 0
		if from < GameState.board_size and GameState.board[from] != 0:
			gain = GameState.sell_value(GameState.board[from])
		GameState.sell_at(from)
		if gain > 0:
			Fx.play("coin")
			Fx.float_text(host, "+%d" % gain, UiUtil.center(to_slot), UiUtil.GOLD)
		UiUtil.pop(to_slot)
		return
	if to_slot.lock_state != 0:
		return
	var result := GameState.drop_on_board(from, to_slot.index)
	if result == "merge":
		var target := board_slots[to_slot.index]
		var code: int = GameState.board[to_slot.index]
		UiUtil.pop(target)
		Fx.play("merge")
		Fx.burst(host, UiUtil.center(target), GameData.crop_color(GameState.item_crop(code)))
		Fx.float_text(host, "L%d" % GameState.item_level(code), UiUtil.center(target), Color.WHITE)
	elif result == "need_more":
		hint_requested.emit("Need %d matching items" % GameData.merge_count)


func refresh() -> void:
	for i in board_slots.size():
		var s := board_slots[i]
		s.lock_state = 1 if i >= GameState.board_size else 0
		var code: int = GameState.board[i]
		if code == 0 or s.lock_state != 0:
			s.crop = -1
		else:
			s.crop = GameState.item_crop(code)
			s.level = GameState.item_level(code)
		s.queue_redraw()
