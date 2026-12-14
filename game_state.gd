extends Node

signal coins_changed(value: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var coins: int = 0
var last_save_unix: int = 0


func _ready() -> void:
	load_game()


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	save_game()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"last_save_unix": int(Time.get_unix_time_from_system()),
	}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	last_save_unix = int(d.get("last_save_unix", 0))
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
