class_name OrderBar
extends HBoxContainer

signal hint_requested(msg: String)

var buttons: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", UiUtil.GAP)
	for i in GameData.order_count:
		var ob := Button.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.custom_minimum_size = Vector2(0, 60)
		ob.add_theme_font_size_override("font_size", 15)
		ob.pressed.connect(_on_pressed.bind(i))
		add_child(ob)
		buttons.append(ob)
	GameState.board_changed.connect(refresh)
	GameState.orders_changed.connect(refresh)
	GameState.upgrades_changed.connect(refresh)
	refresh()


func _on_pressed(i: int) -> void:
	var o: Dictionary = GameState.orders[i]
	var reward := int(o["reward"])
	var level_before := GameState.player_level
	if GameState.deliver(i):
		var host := UiUtil.host(self)
		var pos := UiUtil.center(buttons[i])
		UiUtil.pop(buttons[i])
		Fx.play("order")
		Fx.burst(host, pos, UiUtil.GOLD)
		Fx.float_text(host, "+%d" % reward, pos, UiUtil.GOLD)
		if GameState.player_level > level_before:
			Fx.play("levelup")
			Fx.float_text(host, "LEVEL UP!", Vector2(host.size.x / 2.0, 260.0), Color.WHITE, 52)
	else:
		hint_requested.emit("Need more items on the board")


func refresh() -> void:
	for i in buttons.size():
		if i >= GameState.orders.size():
			continue
		var o: Dictionary = GameState.orders[i]
		var crop_name := GameData.crop_name(int(o["crop"]))
		buttons[i].text = "%s L%d x%d\n+%dc  +%dxp" % [crop_name, int(o["level"]), int(o["count"]), int(o["reward"]), int(o["xp"])]
		var ok := GameState.can_deliver(i)
		UiUtil.set_color(buttons[i], Color("2e7d32") if ok else Color("4a4f58"))
