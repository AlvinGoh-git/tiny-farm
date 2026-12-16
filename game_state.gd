extends Node

signal coins_changed(value: int)
signal board_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 3
const PLOT_COUNT := 25
const BOARD_SIZE := 15
const MAX_LEVEL := 5
const MERGE_COUNT := 2  # items needed per merge (try 3 later)
const CROPS := [
	{"name": "Wheat", "grow": 8, "mult": 1},
	{"name": "Carrot", "grow": 15, "mult": 2},
	{"name": "Corn", "grow": 25, "mult": 3},
]
const SELL_PRICE := [0, 2, 8, 30, 120, 500]

var coins: int = 0
var last_save_unix: int = 0
var selected_crop: int = 0
var plots: Array = []
var plot_crop: Array = []
var board: Array = []  # code = crop * 10 + level, 0 = empty


func _ready() -> void:
	plots.resize(PLOT_COUNT)
	plots.fill(0)
	plot_crop.resize(PLOT_COUNT)
	plot_crop.fill(0)
	board.resize(BOARD_SIZE)
	board.fill(0)
	load_game()


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func item_crop(code: int) -> int:
	return floori(code / 10.0)


func item_level(code: int) -> int:
	return code % 10


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	save_game()


func grow_time(i: int) -> int:
	return CROPS[plot_crop[i]]["grow"]


func plot_state(i: int) -> String:
	if plots[i] == 0:
		return "empty"
	if _now() - plots[i] >= grow_time(i):
		return "ready"
	return "growing"


func seconds_left(i: int) -> int:
	return max(0, grow_time(i) - (_now() - plots[i]))


func first_empty_slot() -> int:
	for i in BOARD_SIZE:
		if board[i] == 0:
			return i
	return -1


func tap_plot(i: int) -> void:
	match plot_state(i):
		"empty":
			plots[i] = _now()
			plot_crop[i] = selected_crop
			save_game()
		"ready":
			var slot := first_empty_slot()
			if slot == -1:
				return
			board[slot] = plot_crop[i] * 10 + 1
			plots[i] = 0
			board_changed.emit()
			save_game()


# returns "move", "merge", "swap", "need_more" or ""
func drop_on_board(from: int, to: int) -> String:
	if from == to:
		return ""
	var a: int = board[from]
	var b: int = board[to]
	if a == 0:
		return ""
	var result := "swap"
	if b == 0:
		board[to] = a
		board[from] = 0
		result = "move"
	elif a == b and item_level(a) < MAX_LEVEL:
		var others: Array = []
		for i in BOARD_SIZE:
			if i != from and i != to and board[i] == a:
				others.append(i)
		var need := MERGE_COUNT - 2
		if others.size() < need:
			return "need_more"
		board[from] = 0
		for k in need:
			board[others[k]] = 0
		board[to] = a + 1
		result = "merge"
	else:
		board[from] = b
		board[to] = a
	board_changed.emit()
	save_game()
	return result


func sell_at(slot: int) -> void:
	var code: int = board[slot]
	if code == 0:
		return
	var mult: int = CROPS[item_crop(code)]["mult"]
	var price: int = SELL_PRICE[item_level(code)] * mult
	board[slot] = 0
	board_changed.emit()
	add_coins(price)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"plots": plots,
		"plot_crop": plot_crop,
		"board": board,
		"selected_crop": selected_crop,
		"last_save_unix": _now(),
	}


func _fill_from(target: Array, saved: Array) -> void:
	for i in target.size():
		target[i] = int(saved[i]) if i < saved.size() else 0


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	last_save_unix = int(d.get("last_save_unix", 0))
	selected_crop = clampi(int(d.get("selected_crop", 0)), 0, CROPS.size() - 1)
	_fill_from(plots, d.get("plots", []))
	_fill_from(plot_crop, d.get("plot_crop", []))
	_fill_from(board, d.get("board", []))
	coins_changed.emit(coins)
	board_changed.emit()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Cannot open save file")
		return
	f.store_string(JSON.stringify(to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		from_dict(parsed)
