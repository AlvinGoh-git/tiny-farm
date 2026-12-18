extends Node

signal coins_changed(value: int)
signal board_changed
signal upgrades_changed
signal orders_changed
signal xp_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 6

var coins: int = 0
var last_save_unix: int = 0
var first_play_unix: int = 0
var sessions: int = 0
var selected_crop: int = 0
var plots_unlocked: int = 9
var board_size: int = 15
var growth_level: int = 0
var player_level: int = 1
var xp: int = 0
var orders: Array = []
var plots: Array = []
var plot_crop: Array = []
var board: Array = []
var plot_rank: Dictionary = {}


func _ready() -> void:
	GameData.load_data()
	plots_unlocked = GameData.plot_start
	board_size = GameData.board_start
	for k in GameData.plot_order.size():
		plot_rank[int(GameData.plot_order[k])] = k
	plots.resize(GameData.plot_count)
	plots.fill(0)
	plot_crop.resize(GameData.plot_count)
	plot_crop.fill(0)
	board.resize(GameData.board_max)
	board.fill(0)
	load_game()
	sessions += 1
	ensure_orders()
	save_game()
	# coins += 5000  # TEST ONLY: remove the # to get +5000 coins on every start
	# add_xp(200)  # TEST ONLY: remove the # to gain XP on every start


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func item_crop(code: int) -> int:
	return floori(code / 10.0)


func item_level(code: int) -> int:
	return code % 10


func sell_value(code: int) -> int:
	return int(GameData.sell_price[item_level(code)]) * GameData.crop_mult(item_crop(code))


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	save_game()


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	save_game()
	return true


# ---------- player level ----------

func xp_needed() -> int:
	return GameData.xp_per_level * player_level


func add_xp(amount: int) -> void:
	xp += amount
	var leveled := false
	while xp >= xp_needed():
		xp -= xp_needed()
		player_level += 1
		leveled = true
	xp_changed.emit()
	if leveled:
		upgrades_changed.emit()
	save_game()


func crop_unlocked(c: int) -> bool:
	return player_level >= GameData.crop_unlock(c)


# ---------- orders ----------

func make_order() -> Dictionary:
	var avail: Array = []
	for c in GameData.crop_count():
		if crop_unlocked(c):
			avail.append(c)
	var crop: int = avail[randi() % avail.size()]
	var max_lv := clampi(1 + player_level, 1, GameData.max_level)
	var lv := randi_range(1, max_lv)
	var count := randi_range(2, 3) if lv == 1 else randi_range(1, 2)
	var base: int = int(GameData.sell_price[lv]) * GameData.crop_mult(crop) * count
	return {
		"crop": crop,
		"level": lv,
		"count": count,
		"reward": roundi(base * 1.5) + 10,
		"xp": 5 * lv * count,
	}


func ensure_orders() -> void:
	while orders.size() < GameData.order_count:
		orders.append(make_order())


func board_count_of(code: int) -> int:
	var n := 0
	for i in board_size:
		if board[i] == code:
			n += 1
	return n


func order_code(i: int) -> int:
	var o: Dictionary = orders[i]
	return int(o["crop"]) * 10 + int(o["level"])


func can_deliver(i: int) -> bool:
	var o: Dictionary = orders[i]
	return board_count_of(order_code(i)) >= int(o["count"])


func deliver(i: int) -> bool:
	if not can_deliver(i):
		return false
	var o: Dictionary = orders[i]
	var code := order_code(i)
	var need := int(o["count"])
	for s in board_size:
		if need > 0 and board[s] == code:
			board[s] = 0
			need -= 1
	var reward := int(o["reward"])
	var xp_gain := int(o["xp"])
	orders[i] = make_order()
	board_changed.emit()
	orders_changed.emit()
	add_xp(xp_gain)
	add_coins(reward)
	return true


# ---------- plots ----------

func plot_unlocked(i: int) -> bool:
	return int(plot_rank.get(i, 999)) < plots_unlocked


func next_plot_index() -> int:
	if plots_unlocked >= GameData.plot_count:
		return -1
	return int(GameData.plot_order[plots_unlocked])


func next_plot_price() -> int:
	if plots_unlocked >= GameData.plot_count:
		return -1
	return int(GameData.plot_prices[plots_unlocked - GameData.plot_start])


func buy_plot() -> bool:
	var price := next_plot_price()
	if price < 0 or not spend_coins(price):
		return false
	plots_unlocked += 1
	upgrades_changed.emit()
	save_game()
	return true


# ---------- board ----------

func board_price() -> int:
	if board_size >= GameData.board_max:
		return -1
	return GameData.board_expand_price


func buy_board() -> bool:
	var price := board_price()
	if price < 0 or not spend_coins(price):
		return false
	board_size = GameData.board_max
	upgrades_changed.emit()
	board_changed.emit()
	save_game()
	return true


# ---------- growth upgrade ----------

func growth_price() -> int:
	if growth_level >= GameData.growth_prices.size():
		return -1
	return int(GameData.growth_prices[growth_level])


func buy_growth() -> bool:
	var price := growth_price()
	if price < 0 or not spend_coins(price):
		return false
	growth_level += 1
	upgrades_changed.emit()
	save_game()
	return true


func crop_grow_time(c: int) -> int:
	var base := GameData.crop_grow(c)
	return maxi(2, roundi(base * pow(GameData.growth_factor, growth_level)))


func grow_time(i: int) -> int:
	return crop_grow_time(plot_crop[i])


# ---------- farming ----------

func plot_state(i: int) -> String:
	if not plot_unlocked(i):
		return "locked"
	if plots[i] == 0:
		return "empty"
	if _now() - plots[i] >= grow_time(i):
		return "ready"
	return "growing"


func seconds_left(i: int) -> int:
	return maxi(0, grow_time(i) - (_now() - plots[i]))


func first_empty_slot() -> int:
	for i in board_size:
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
	if from == to or from >= board_size or to >= board_size:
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
	elif a == b and item_level(a) < GameData.max_level:
		var others: Array = []
		for i in board_size:
			if i != from and i != to and board[i] == a:
				others.append(i)
		var need := GameData.merge_count - 2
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
	if slot >= board_size:
		return
	var code: int = board[slot]
	if code == 0:
		return
	var price := sell_value(code)
	board[slot] = 0
	board_changed.emit()
	add_coins(price)


# ---------- reset ----------

func reset_all() -> void:
	coins = 0
	selected_crop = 0
	plots_unlocked = GameData.plot_start
	board_size = GameData.board_start
	growth_level = 0
	player_level = 1
	xp = 0
	first_play_unix = _now()
	sessions = 1
	orders.clear()
	plots.fill(0)
	plot_crop.fill(0)
	board.fill(0)
	ensure_orders()
	coins_changed.emit(coins)
	board_changed.emit()
	upgrades_changed.emit()
	orders_changed.emit()
	xp_changed.emit()
	save_game()


# ---------- save / load ----------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"plots": plots,
		"plot_crop": plot_crop,
		"board": board,
		"selected_crop": selected_crop,
		"plots_unlocked": plots_unlocked,
		"board_size": board_size,
		"growth_level": growth_level,
		"player_level": player_level,
		"xp": xp,
		"orders": orders,
		"first_play_unix": first_play_unix,
		"sessions": sessions,
		"last_save_unix": _now(),
	}


func _arr(d: Dictionary, key: String) -> Array:
	var v = d.get(key, [])
	if v is Array:
		return v
	return []


func _fill_from(target: Array, saved: Array) -> void:
	for i in target.size():
		target[i] = int(saved[i]) if i < saved.size() else 0


func from_dict(d: Dictionary) -> void:
	coins = maxi(0, int(d.get("coins", 0)))
	last_save_unix = int(d.get("last_save_unix", 0))
	first_play_unix = int(d.get("first_play_unix", 0))
	if first_play_unix <= 0:
		first_play_unix = _now()
	sessions = maxi(0, int(d.get("sessions", 0)))
	player_level = maxi(1, int(d.get("player_level", 1)))
	xp = maxi(0, int(d.get("xp", 0)))
	selected_crop = clampi(int(d.get("selected_crop", 0)), 0, GameData.crop_count() - 1)
	if not crop_unlocked(selected_crop):
		selected_crop = 0
	plots_unlocked = clampi(int(d.get("plots_unlocked", GameData.plot_start)), GameData.plot_start, GameData.plot_count)
	board_size = clampi(int(d.get("board_size", GameData.board_start)), GameData.board_start, GameData.board_max)
	growth_level = clampi(int(d.get("growth_level", 0)), 0, GameData.growth_prices.size())
	_fill_from(plots, _arr(d, "plots"))
	_fill_from(plot_crop, _arr(d, "plot_crop"))
	_fill_from(board, _arr(d, "board"))
	for i in plot_crop.size():
		plot_crop[i] = clampi(int(plot_crop[i]), 0, GameData.crop_count() - 1)
	for i in board.size():
		var code: int = board[i]
		if code != 0 and (item_crop(code) >= GameData.crop_count() or item_level(code) < 1 or item_level(code) > GameData.max_level):
			board[i] = 0
	for i in GameData.plot_count:
		if not plot_unlocked(i):
			plots[i] = 0
	orders.clear()
	for o in _arr(d, "orders"):
		if o is Dictionary and o.has("crop") and o.has("level") and o.has("count"):
			var entry := {}
			entry["crop"] = clampi(int(o["crop"]), 0, GameData.crop_count() - 1)
			entry["level"] = clampi(int(o["level"]), 1, GameData.max_level)
			entry["count"] = maxi(1, int(o["count"]))
			entry["reward"] = int(o.get("reward", 10))
			entry["xp"] = int(o.get("xp", 5))
			orders.append(entry)
	while orders.size() > GameData.order_count:
		orders.pop_back()
	coins_changed.emit(coins)
	board_changed.emit()
	upgrades_changed.emit()
	xp_changed.emit()


func _migrate(d: Dictionary) -> Dictionary:
	var ver := int(d.get("version", 1))
	while ver < SAVE_VERSION:
		match ver:
			5:
				# v5 -> v6: retention-tracking fields
				if not d.has("first_play_unix"):
					d["first_play_unix"] = int(d.get("last_save_unix", 0))
				if not d.has("sessions"):
					d["sessions"] = 0
		ver += 1
	d["version"] = ver
	return d


func _backup(text: String, path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Cannot open save file")
		return
	f.store_string(JSON.stringify(to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		first_play_unix = _now()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_backup(text, "user://save_corrupt.json")
		first_play_unix = _now()
		return
	var d: Dictionary = parsed
	var ver := int(d.get("version", 1))
	if ver < SAVE_VERSION:
		_backup(text, "user://save_backup_v%d.json" % ver)
		d = _migrate(d)
	from_dict(d)
