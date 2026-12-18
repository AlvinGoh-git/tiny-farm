class_name Slot
extends Control

signal tapped(slot: Slot)
signal dropped_on(from_index: int, to_slot: Slot)

enum Kind { PLOT, BOARD, SELL }

static var _tex_cache := {}

var kind: Kind = Kind.BOARD
var index := 0
var crop := -1
var level := 1
var progress := 0.0
var is_ready := false
var caption := ""
var lock_state := 0  # 0 = open, 1 = locked, 2 = can be bought
var price := 0


func _init() -> void:
	# M1: keep pixel art sharp
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func crop_texture(c: int) -> Texture2D:
	if not _tex_cache.has(c):
		var path := "res://art/%s.png" % GameData.crop_id(c)
		_tex_cache[c] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[c]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit(self)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if kind != Kind.BOARD or crop < 0 or lock_state != 0:
		return null
	var preview := Slot.new()
	preview.kind = Kind.BOARD
	preview.crop = crop
	preview.level = level
	preview.size = size
	preview.modulate = Color(1, 1, 1, 0.9)
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = -size / 2.0
	set_drag_preview(holder)
	return {"from": index}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return kind != Kind.PLOT and lock_state == 0 and data is Dictionary and data.has("from")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	dropped_on.emit(int(data["from"]), self)


func _text(txt: String, pos: Vector2, fs: int, col: Color, w := -1.0) -> void:
	var width := size.x if w < 0.0 else w
	draw_string(ThemeDB.fallback_font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, width, fs, col)


func _ellipse(c: Vector2, rx: float, ry: float, n := 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	pts.append(a)
	pts.append(b)
	pts.append(c)
	draw_colored_polygon(pts, col)


func _draw_lock(center: Vector2, u: float, col: Color) -> void:
	var w := u * 0.7
	var h := u * 0.5
	draw_arc(center + Vector2(0, -h * 0.1), w * 0.32, PI, TAU, 12, col, maxf(2.0, u * 0.1))
	draw_rect(Rect2(center + Vector2(-w / 2.0, -h * 0.1), Vector2(w, h)), col)


# M1: badge colour by level (1 grey ... 5 gold)
func _badge_color(l: int) -> Color:
	match l:
		1:
			return Color("6b7280")
		2:
			return Color("3b82f6")
		3:
			return Color("8b5cf6")
		4:
			return Color("ec4899")
	return Color("ffd54a")


# M1: draw the picture fitted inside a square, keeping its shape
func _draw_tex(tex: Texture2D, center: Vector2, u: float) -> void:
	var ts := tex.get_size()
	var s := (u * 2.0) / maxf(ts.x, ts.y)
	var sz := ts * s
	draw_texture_rect(tex, Rect2(center - sz / 2.0, sz), false)


func _draw_crop(center: Vector2, u: float, c: int) -> void:
	# M1: soft shadow under the crop
	draw_colored_polygon(_ellipse(center + Vector2(0, u * 0.9), u * 0.7, u * 0.16), Color(0, 0, 0, 0.25))
	var tex := Slot.crop_texture(c)
	if tex != null:
		_draw_tex(tex, center, u)
		return
	if c == 0:
		draw_line(center + Vector2(0, u), center + Vector2(0, -u * 0.7), Color("7a9a3a"), u * 0.1)
		for k in 4:
			var y := -u * 0.7 + k * u * 0.38
			draw_colored_polygon(_ellipse(center + Vector2(-u * 0.2, y), u * 0.12, u * 0.22), Color("e8c547"))
			draw_colored_polygon(_ellipse(center + Vector2(u * 0.2, y), u * 0.12, u * 0.22), Color("e8c547"))
		draw_colored_polygon(_ellipse(center + Vector2(0, -u * 0.95), u * 0.12, u * 0.24), Color("f2d65e"))
	elif c == 1:
		_tri(center + Vector2(-u * 0.3, -u * 0.35), center + Vector2(u * 0.3, -u * 0.35), center + Vector2(0, u), Color("f08a24"))
		draw_line(center + Vector2(-u * 0.15, -u * 0.05), center + Vector2(u * 0.1, -u * 0.05), Color("c86a10"), u * 0.06)
		draw_line(center + Vector2(-u * 0.08, u * 0.3), center + Vector2(u * 0.08, u * 0.3), Color("c86a10"), u * 0.06)
		for dx in [-0.25, 0.0, 0.25]:
			draw_line(center + Vector2(0, -u * 0.35), center + Vector2(dx * u, -u * 0.95), Color("4caf50"), u * 0.14)
	elif c == 2:
		_tri(center + Vector2(0, u), center + Vector2(-u * 0.55, -u * 0.1), center + Vector2(-u * 0.05, u * 0.2), Color("4caf50"))
		_tri(center + Vector2(0, u), center + Vector2(u * 0.55, -u * 0.1), center + Vector2(u * 0.05, u * 0.2), Color("3f9a44"))
		draw_colored_polygon(_ellipse(center + Vector2(0, -u * 0.15), u * 0.3, u * 0.72), Color("f2c230"))
		for row in 4:
			for cx in 2:
				draw_circle(center + Vector2((cx - 0.5) * u * 0.28, -u * 0.55 + row * u * 0.3), u * 0.06, Color("d9a010"))
	else:
		draw_circle(center, u * 0.6, GameData.crop_color(c))


func _draw() -> void:
	var bg := StyleBoxFlat.new()
	bg.set_corner_radius_all(14)
	if lock_state == 1:
		bg.bg_color = Color("2a2d34")
	elif lock_state == 2:
		bg.bg_color = Color("4a3b1f")
		bg.border_color = Color("ffd54a")
		bg.set_border_width_all(3)
	elif kind == Kind.PLOT:
		bg.bg_color = Color("6b4a2f")
	elif kind == Kind.BOARD:
		bg.bg_color = Color("3a3f4a")
	else:
		bg.bg_color = Color("8a3b3b")
	if is_ready and lock_state == 0:
		bg.border_color = Color("ffd54a")
		bg.set_border_width_all(4)
	bg.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))

	var center := size / 2.0
	var u := minf(size.x, size.y) * 0.5
	if lock_state == 1:
		_draw_lock(center, u, Color(1, 1, 1, 0.22))
		return
	if lock_state == 2:
		_draw_lock(center + Vector2(0, -u * 0.2), u * 0.85, Color("ffd54a"))
		_text(str(price), Vector2(0, size.y - 8.0), 18, Color("ffd54a"))
		return
	if kind == Kind.SELL:
		_text("DROP HERE TO SELL", Vector2(0, center.y + 8.0), 22, Color.WHITE)
	elif kind == Kind.PLOT:
		if crop < 0:
			_text(caption, Vector2(0, center.y + 7.0), 20, Color(1, 1, 1, 0.55))
		else:
			_draw_crop(center + Vector2(0, -4), u * (0.3 + 0.5 * progress), crop)
			if not caption.is_empty():
				_text(caption, Vector2(0, size.y - 8.0), 16, Color.WHITE)
	else:
		if crop >= 0:
			# M1: bigger size range, level 1 small ... level 5 fills the slot
			_draw_crop(center + Vector2(0, -3), u * (0.4 + 0.11 * level), crop)
			# M1: coloured level badge
			var bc := Vector2(size.x - 15.0, size.y - 15.0)
			draw_circle(bc, 12.0, _badge_color(level))
			draw_arc(bc, 12.0, 0.0, TAU, 20, Color(1, 1, 1, 0.9), 2.0)
			var tc := Color("3a2a00") if level >= 5 else Color.WHITE
			_text(str(level), Vector2(size.x - 27.0, size.y - 9.0), 16, tc, 24.0)
