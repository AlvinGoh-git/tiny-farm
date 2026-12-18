class_name GameData
extends RefCounted

const PATH := "res://data/game_data.json"

static var loaded := false
static var max_level := 5
static var merge_count := 2
static var sell_price: Array = []
static var crops: Array = []
static var plot_start := 9
static var plot_count := 25
static var plot_order: Array = []
static var plot_prices: Array = []
static var board_start := 15
static var board_max := 20
static var board_expand_price := 500
static var growth_factor := 0.9
static var growth_prices: Array = []
static var order_count := 3
static var xp_per_level := 30


static func _read_json() -> Dictionary:
	var res = load(PATH)
	if res is JSON and res.data is Dictionary:
		return res.data
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			return parsed
	return {}


static func _ints(a: Array) -> Array:
	var out: Array = []
	for v in a:
		out.append(int(v))
	return out


static func load_data() -> void:
	if loaded:
		return
	var d := _read_json()
	if d.is_empty():
		push_error("GameData: cannot read " + PATH)
		return
	loaded = true
	max_level = int(d.get("max_level", 5))
	merge_count = int(d.get("merge_count", 2))
	sell_price = _ints(d.get("sell_price", []))
	crops.clear()
	for item in d.get("crops", []):
		var cd: Dictionary = item
		var e := {}
		e["id"] = str(cd.get("id", "crop"))
		e["name"] = str(cd.get("name", "Crop"))
		e["grow"] = int(cd.get("grow", 10))
		e["mult"] = int(cd.get("mult", 1))
		e["unlock"] = int(cd.get("unlock", 1))
		e["color"] = Color(str(cd.get("color", "ffffff")))
		crops.append(e)
	var p: Dictionary = d.get("plots", {})
	plot_start = int(p.get("start", 9))
	plot_count = int(p.get("count", 25))
	plot_order = _ints(p.get("order", []))
	plot_prices = _ints(p.get("prices", []))
	var b: Dictionary = d.get("board", {})
	board_start = int(b.get("start", 15))
	board_max = int(b.get("max", 20))
	board_expand_price = int(b.get("expand_price", 500))
	var g: Dictionary = d.get("growth", {})
	growth_factor = float(g.get("factor", 0.9))
	growth_prices = _ints(g.get("prices", []))
	var o: Dictionary = d.get("orders", {})
	order_count = int(o.get("count", 3))
	var x: Dictionary = d.get("xp", {})
	xp_per_level = int(x.get("per_level", 30))


static func crop_count() -> int:
	return crops.size()


static func crop_id(c: int) -> String:
	return crops[c]["id"]


static func crop_name(c: int) -> String:
	return crops[c]["name"]


static func crop_grow(c: int) -> int:
	return crops[c]["grow"]


static func crop_mult(c: int) -> int:
	return crops[c]["mult"]


static func crop_unlock(c: int) -> int:
	return crops[c]["unlock"]


static func crop_color(c: int) -> Color:
	return crops[c]["color"]
