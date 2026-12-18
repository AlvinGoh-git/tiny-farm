class_name UiUtil
extends RefCounted

const COLS := 5
const GAP := 8
const MARGIN := 24
const GOLD := Color("ffd54a")


static func tile_size(vp: Vector2) -> Vector2:
	var tw := floorf((vp.x - MARGIN * 2 - GAP * (COLS - 1)) / COLS)
	var th := minf(tw, floorf((vp.y - 450.0) / 9.8))
	th = maxf(th, 30.0)
	return Vector2(tw, th)


static func host(n: Node) -> Control:
	return n.get_tree().current_scene as Control


static func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0


static func set_color(b: Button, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color.WHITE)


static func pop(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(1.25, 1.25)
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
