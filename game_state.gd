extends Node

signal coins_changed(value: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2
const PLOT_COUNT := 25
const GROW_SECONDS := 10
const HARVEST_COINS := 5

var coins: int = 0
var last_save_unix: int = 0
var plots: Array = []  # per plot: unix time planted, 0 = empty


func _ready() -> void:
	plots.resize(PLOT_COUNT)
	plots.fill(0)
	load_game()


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	save_game()


func plot_state(i: int) -> String:
	if plots[i] == 0:
		return "empty"
	if _now() - plots[i] >= GROW_SECONDS:
		return "ready"
	return "growing"


func seconds_left(i: int) -> int:
	return max(0, GROW_SECONDS - (_now() - plots[i]))


func tap_plot(i: int) -> void:
	match plot_state(i):
		"empty":
			plots[i] = _now()
			save_game()
		"ready":
			plots[i] = 0
			add_coins(HARVEST_COINS)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"plots": plots,
		"last_save_unix": _now(),
	}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	last_save_unix = int(d.get("last_save_unix", 0))
	var saved: Array = d.get("plots", [])
	for i in PLOT_COUNT:
		plots[i] = int(saved[i]) if i < saved.size() else 0
	coins_changed.emit(coins)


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
