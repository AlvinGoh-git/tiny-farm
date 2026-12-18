extends Control

var hud: Hud
var settings: SettingsPanel


func _ready() -> void:
	GameData.load_data()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# remove the old Label and Grid that the scene file still contains
	for c in get_children():
		c.queue_free()

	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = UiUtil.MARGIN
	box.offset_right = -UiUtil.MARGIN
	box.offset_top = 16
	box.add_theme_constant_override("separation", 10)

	hud = Hud.new()
	box.add_child(hud)
	hud.settings_requested.connect(_on_settings_requested)

	var order_bar := OrderBar.new()
	box.add_child(order_bar)
	var farm := FarmView.new()
	box.add_child(farm)
	var board_view := BoardView.new()
	box.add_child(board_view)
	var shop := ShopBar.new()
	box.add_child(shop)

	order_bar.hint_requested.connect(hud.show_hint)
	farm.hint_requested.connect(hud.show_hint)
	board_view.hint_requested.connect(hud.show_hint)
	shop.hint_requested.connect(hud.show_hint)

	settings = SettingsPanel.new()
	add_child(settings)


func _on_settings_requested() -> void:
	settings.open()
