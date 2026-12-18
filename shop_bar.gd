class_name ShopBar
extends HBoxContainer

signal hint_requested(msg: String)

var growth_button: Button
var board_button: Button


func _ready() -> void:
	add_theme_constant_override("separation", UiUtil.GAP)

	growth_button = Button.new()
	growth_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	growth_button.pressed.connect(_on_growth_pressed)
	add_child(growth_button)

	board_button = Button.new()
	board_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_button.pressed.connect(_on_board_pressed)
	add_child(board_button)

	GameState.coins_changed.connect(_on_coins)
	GameState.upgrades_changed.connect(refresh)
	refresh()


func _on_coins(_value: int) -> void:
	refresh()


func _on_growth_pressed() -> void:
	var price := GameState.growth_price()
	if price < 0:
		return
	if GameState.buy_growth():
		Fx.play("coin")
		Fx.burst(UiUtil.host(self), UiUtil.center(growth_button), UiUtil.GOLD)
	else:
		hint_requested.emit("Need %d coins" % price)


func _on_board_pressed() -> void:
	var price := GameState.board_price()
	if price < 0:
		return
	if GameState.buy_board():
		Fx.play("coin")
		Fx.burst(UiUtil.host(self), UiUtil.center(board_button), UiUtil.GOLD)
	else:
		hint_requested.emit("Need %d coins" % price)


func refresh() -> void:
	var gp := GameState.growth_price()
	if gp < 0:
		growth_button.text = "Growth MAX"
		UiUtil.set_color(growth_button, Color("3a3f4a"))
	else:
		growth_button.text = "Growth Lv%d: %d" % [GameState.growth_level, gp]
		UiUtil.set_color(growth_button, Color("2e7d32") if GameState.coins >= gp else Color("4a4f58"))
	var bp := GameState.board_price()
	if bp < 0:
		board_button.text = "Board MAX"
		UiUtil.set_color(board_button, Color("3a3f4a"))
	else:
		board_button.text = "Board +5: %d" % bp
		UiUtil.set_color(board_button, Color("2e7d32") if GameState.coins >= bp else Color("4a4f58"))
