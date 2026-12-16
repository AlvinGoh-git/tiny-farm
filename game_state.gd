extends Node

signal coins_changed(value: int)
signal board_changed
signal upgrades_changed
signal orders_changed
signal xp_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 5
const PLOT_COUNT := 25
const PLOT_START := 9
const PLOT_ORDER := [0, 1, 2, 5, 6, 7, 10, 11, 12, 3, 8, 13, 4, 9, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24]
const PLOT_PRICES := [100, 180, 300, 450, 650, 900, 1200, 1600, 2100, 2700, 3400, 4200, 5200, 6400, 7800, 9500]
const BOARD_START := 15
const BOARD_MAX := 20
const BOARD_EXPAND_PRICE := 500
const MAX_LEVEL := 5
const MERGE_COUNT := 2
const GROWTH_FACTOR := 0.9
const GROWTH_PRICES := [150, 400, 900, 1800, 3500]
const ORDER_COUNT := 3
const CROPS := [
	{"name": "Wheat", "grow": 8, "mult": 1, "unlock": 1},
	{"name": "Carrot", "grow": 15, "mult": 2, "unlock": 2},
	{"name": "Corn", "grow": 25, "mult": 3, "unlock": 3},
]
const SELL_PRICE := [0, 2, 8, 30, 120, 500]

var coins: int = 0
var last_save_unix: int = 0
var selected_crop: int = 0
var plots_unlocked: int = PLOT_START
var board_size: int = BOARD_START
var growth_level: int = 0
var player_level: int = 1
var xp: int = 0
var orders: Array = []
var plots: Array = []
var plot_crop: Array = []
var board: Array = []
var plot_rank: Dictionary = {}


func _ready() -> void:
	for k in PLOT_ORDER.size():
		plot_rank[PLOT_ORDER[k]] = k
	plots.resize(PLOT_COUNT)
	plots.fill(0)
	plot_crop.resize(PLOT_COUNT)
	plot_crop.fill(0)
	board.resize(BOARD_MAX)
	board.fill(0)
	load_game()
	ensure_orders()
	# coins += 5000  # TEST ONLY: remove the # to get +5000 coins on every start
	# add_xp(200)  # TEST ONLY: remove the # to gain XP on every start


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


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	save_game()
	return true


# ---------- player level ----------

func xp_needed() -> int:
	return 30 * player_level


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
	return player_level >= int(CROPS[c]["unlock"])


# ---------- orders ----------

func make_order() -> Dictionary:
	var avail: Array = []
	for c in CROPS.size():
		if crop_unlocked(c):
			avail.append(c)
	var crop: int = avail[randi() % avail.size()]
	var max_lv := clampi(1 + player_level, 1, MAX_LEVEL)
	var lv := randi_range(1, max_lv)
	var count := randi_range(2, 3) if lv == 1 else randi_range(1, 2)
	var mult: int = CROPS[crop]["mult"]
	var base: int = SELL_PRICE[lv] * mult * count
	return {
		"crop": crop,
		"level": lv,
		"count": count,
		"reward": roundi(base * 1.5) + 10,
		"xp": 5 * lv * count,
	}


func ensure_orders() -> void:
	while orders.size() < ORDER_COUNT:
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
	if plots_unlocked >= PLOT_COUNT:
		return -1
	return PLOT_ORDER[plots_unlocked]


func next_plot_price() -> int:
	if plots_unlocked >= PLOT_COUNT:
		return -1
	return PLOT_PRICES[plots_unlocked - PLOT_START]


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
	if board_size >= BOARD_MAX:
		return -1
	return BOARD_EXPAND_PRICE


func buy_board() -> bool:
	var price := board_price()
	if price < 0 or not spend_coins(price):
		return false
	board_size = BOARD_MAX
	upgrades_changed.emit()
	board_changed.emit()
	save_game()
	return true


# ---------- growth upgrade ----------

func growth_price() -> int:
	if growth_level >= GROWTH_PRICES.size():
		return -1
	return GROWTH_PRICES[growth_level]


func buy_growth() -> bool:
	var price := growth_price()
	if price < 0 or not spend_coins(price):
		return false
	growth_level += 1
	upgrades_changed.emit()
	save_game()
	return true


func crop_grow_time(c: int) -> int:
	var base: int = CROPS[c]["grow"]
	return maxi(2, roundi(base * pow(GROWTH_FACTOR, growth_level)))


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
	elif a == b and item_level(a) < MAX_LEVEL:
		var others: Array = []
		for i in board_size:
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
	if slot >= board_size:
		return
	var code: int = board[slot]
	if code == 0:
		return
	var mult: int = CROPS[item_crop(code)]["mult"]
	var price: int = SELL_PRICE[item_level(code)] * mult
	board[slot] = 0
	board_changed.emit()
	add_coins(price)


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
		"last_save_unix": _now(),
	}


func _fill_from(target: Array, saved: Array) -> void:
	for i in target.size():
		target[i] = int(saved[i]) if i < saved.size() else 0


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	last_save_unix = int(d.get("last_save_unix", 0))
	player_level = maxi(1, int(d.get("player_level", 1)))
	xp = maxi(0, int(d.get("xp", 0)))
	selected_crop = clampi(int(d.get("selected_crop", 0)), 0, CROPS.size() - 1)
	if not crop_unlocked(selected_crop):
		selected_crop = 0
	plots_unlocked = clampi(int(d.get("plots_unlocked", PLOT_START)), PLOT_START, PLOT_COUNT)
	board_size = clampi(int(d.get("board_size", BOARD_START)), BOARD_START, BOARD_MAX)
	growth_level = clampi(int(d.get("growth_level", 0)), 0, GROWTH_PRICES.size())
	_fill_from(plots, d.get("plots", []))
	_fill_from(plot_crop, d.get("plot_crop", []))
	_fill_from(board, d.get("board", []))
	for i in PLOT_COUNT:
		if not plot_unlocked(i):
			plots[i] = 0
	orders.clear()
	var saved_orders = d.get("orders", [])
	if saved_orders is Array:
		for o in saved_orders:
			if o is Dictionary and o.has("crop") and o.has("level") and o.has("count"):
				orders.append({
					"crop": clampi(int(o["crop"]), 0, CROPS.size() - 1),
					"level": clampi(int(o["level"]), 1, MAX_LEVEL),
					"count": maxi(1, int(o["count"])),
					"reward": int(o.get("reward", 10)),
					"xp": int(o.get("xp", 5)),
				})
	while orders.size() > ORDER_COUNT:
		orders.pop_back()
	coins_changed.emit(coins)
	board_changed.emit()
	upgrades_changed.emit()
	xp_changed.emit()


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
		
		
func reset_all() -> void:
	coins = 0
	selected_crop = 0
	plots_unlocked = PLOT_START
	board_size = BOARD_START
	growth_level = 0
	player_level = 1
	xp = 0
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
