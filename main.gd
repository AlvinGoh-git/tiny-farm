extends Control

const COLS := 5
const GAP := 8
const MARGIN := 24
const CROP_COLORS := [Color("e8c547"), Color("f08a24"), Color("6bbf59")]
const GOLD := Color("ffd54a")

@onready var label: Label = $Label
@onready var grid: GridContainer = $Grid

var plot_slots: Array[Slot] = []
var board_slots: Array[Slot] = []
var crop_buttons: Array[Button] = []
var order_buttons: Array[Button] = []
var board_grid: GridContainer
var sell_slot: Slot
var growth_button: Button
var board_button: Button
var xp_bar: ProgressBar

var settings_overlay: Control
var settings_panel: PanelContainer
var sound_check: CheckButton
var volume_slider: HSlider
var reset_button: Button
var reset_armed := false
var reset_token := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = MARGIN
	box.offset_right = -MARGIN
	box.offset_top = 16
	box.add_theme_constant_override("separation", 10)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", GAP)
	box.add_child(top_row)

	label.reparent(top_row)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)

	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.custom_minimum_size = Vector2(0, 40)
	settings_button.add_theme_font_size_override("font_size", 16)
	settings_button.pressed.connect(_open_settings)
	top_row.add_child(settings_button)

	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(0, 12)
	box.add_child(xp_bar)

	var order_row := HBoxContainer.new()
	order_row.add_theme_constant_override("separation", GAP)
	box.add_child(order_row)
	for i in GameState.ORDER_COUNT:
		var ob := Button.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.custom_minimum_size = Vector2(0, 60)
		ob.add_theme_font_size_override("font_size", 15)
		ob.pressed.connect(_on_order_pressed.bind(i))
		order_row.add_child(ob)
		order_buttons.append(ob)

	var crop_row := HBoxContainer.new()
	crop_row.add_theme_constant_override("separation", GAP)
	box.add_child(crop_row)
	for c in GameState.CROPS.size():
		var cb := Button.new()
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(_on_crop_pressed.bind(c))
		crop_row.add_child(cb)
		crop_buttons.append(cb)

	grid.reparent(box)
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	for i in GameState.PLOT_COUNT:
		var s := Slot.new()
		s.kind = Slot.Kind.PLOT
		s.index = i
		s.tapped.connect(_on_plot_tapped)
		grid.add_child(s)
		plot_slots.append(s)

	board_grid = GridContainer.new()
	board_grid.columns = COLS
	board_grid.add_theme_constant_override("h_separation", GAP)
	board_grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(board_grid)
	for i in GameState.BOARD_MAX:
		var s := Slot.new()
		s.kind = Slot.Kind.BOARD
		s.index = i
		s.dropped_on.connect(_on_drop)
		board_grid.add_child(s)
		board_slots.append(s)

	sell_slot = Slot.new()
	sell_slot.kind = Slot.Kind.SELL
	sell_slot.dropped_on.connect(_on_drop)
	box.add_child(sell_slot)

	var shop_row := HBoxContainer.new()
	shop_row.add_theme_constant_override("separation", GAP)
	box.add_child(shop_row)
	growth_button = Button.new()
	growth_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	growth_button.pressed.connect(_on_growth_pressed)
	shop_row.add_child(growth_button)
	board_button = Button.new()
	board_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_button.pressed.connect(_on_board_pressed)
	shop_row.add_child(board_button)

	_build_settings()

	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_refresh_grid)
	add_child(t)

	GameState.coins_changed.connect(_refresh_coins)
	GameState.coins_changed.connect(_refresh_shop)
	GameState.xp_changed.connect(_refresh_coins)
	GameState.board_changed.connect(_refresh_board)
	GameState.board_changed.connect(_refresh_orders)
	GameState.orders_changed.connect(_refresh_orders)
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	get_viewport().size_changed.connect(_layout)

	_layout()
	_refresh_coins()
	_refresh_crops()
	_refresh_grid()
	_refresh_board()
	_refresh_orders()
	_refresh_shop()


# ---------- settings panel ----------

func _build_settings() -> void:
	settings_overlay = ColorRect.new()
	settings_overlay.color = Color(0, 0, 0, 0.65)
	settings_overlay.visible = false
	add_child(settings_overlay)
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	settings_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	settings_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a2d34")
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(20)
	settings_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(settings_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	settings_panel.add_child(v)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	v.add_child(title)

	sound_check = CheckButton.new()
	sound_check.text = "Sound effects"
	sound_check.add_theme_font_size_override("font_size", 20)
	sound_check.toggled.connect(_on_sound_toggled)
	v.add_child(sound_check)

	var vol_label := Label.new()
	vol_label.text = "Volume"
	vol_label.add_theme_font_size_override("font_size", 18)
	v.add_child(vol_label)

	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.custom_minimum_size = Vector2(0, 36)
	volume_slider.value_changed.connect(_on_volume_changed)
	volume_slider.drag_ended.connect(_on_volume_drag_ended)
	v.add_child(volume_slider)

	reset_button = Button.new()
	reset_button.custom_minimum_size = Vector2(0, 50)
	reset_button.add_theme_font_size_override("font_size", 18)
	reset_button.pressed.connect(_on_reset_pressed)
	v.add_child(reset_button)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(0, 50)
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.pressed.connect(_close_settings)
	v.add_child(close_button)


func _open_settings() -> void:
	sound_check.set_pressed_no_signal(Fx.sound_on)
	volume_slider.set_value_no_signal(Fx.volume)
	_disarm_reset()
	settings_panel.custom_minimum_size = Vector2(minf(360.0, size.x - 48.0), 0)
	settings_overlay.visible = true


func _close_settings() -> void:
	_disarm_reset()
	settings_overlay.visible = false


func _on_sound_toggled(on: bool) -> void:
	Fx.set_sound_on(on)
	if on:
		Fx.play("coin")


func _on_volume_changed(value: float) -> void:
	Fx.set_volume(value)


func _on_volume_drag_ended(_changed: bool) -> void:
	Fx.play("coin")


func _disarm_reset() -> void:
	reset_armed = false
	reset_token += 1
	reset_button.text = "Reset progress"
	_set_color(reset_button, Color("4a4f58"))


func _on_reset_pressed() -> void:
	if not reset_armed:
		reset_armed = true
		reset_token += 1
		var my_token := reset_token
		reset_button.text = "Tap again to confirm"
		_set_color(reset_button, Color("b3261e"))
		get_tree().create_timer(3.0).timeout.connect(func():
			if reset_armed and my_token == reset_token:
				_disarm_reset())
		return
	GameState.reset_all()
	_close_settings()


# ---------- layout and helpers ----------

func _layout() -> void:
	var vp := get_viewport_rect().size
	var tw := floorf((vp.x - MARGIN * 2 - GAP * (COLS - 1)) / COLS)
	var th := minf(tw, floorf((vp.y - 450.0) / 9.8))
	th = maxf(th, 30.0)
	for s in plot_slots:
		s.custom_minimum_size = Vector2(tw, th)
	for s in board_slots:
		s.custom_minimum_size = Vector2(tw, th)
	sell_slot.custom_minimum_size = Vector2(0, th * 0.8)


func _center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0


func _pop(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(1.25, 1.25)
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hint(msg: String) -> void:
	Fx.play("error")
	label.text = msg
	get_tree().create_timer(1.2).timeout.connect(func(): _refresh_coins())


func _set_color(b: Button, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color.WHITE)


# ---------- input handlers ----------

func _on_crop_pressed(c: int) -> void:
	if not GameState.crop_unlocked(c):
		var need: int = GameState.CROPS[c]["unlock"]
		_hint("Unlocks at level %d" % need)
		return
	GameState.selected_crop = c
	_refresh_crops()


func _on_order_pressed(i: int) -> void:
	var o: Dictionary = GameState.orders[i]
	var reward := int(o["reward"])
	var level_before := GameState.player_level
	if GameState.deliver(i):
		var pos := _center(order_buttons[i])
		_pop(order_buttons[i])
		Fx.play("order")
		Fx.burst(self, pos, GOLD)
		Fx.float_text(self, "+%d" % reward, pos, GOLD)
		if GameState.player_level > level_before:
			Fx.play("levelup")
			Fx.float_text(self, "LEVEL UP!", Vector2(size.x / 2.0, 260.0), Color.WHITE, 52)
	else:
		_hint("Need more items on the board")


func _on_plot_tapped(s: Slot) -> void:
	var i := s.index
	if not GameState.plot_unlocked(i):
		if i == GameState.next_plot_index():
			var price := GameState.next_plot_price()
			if GameState.buy_plot():
				_pop(s)
				Fx.play("coin")
				Fx.burst(self, _center(s), GOLD)
			else:
				_hint("Need %d coins" % price)
		return
	var st := GameState.plot_state(i)
	if st == "ready" and GameState.first_empty_slot() == -1:
		_hint("Board full! Merge or sell first")
		return
	var crop_idx: int = GameState.plot_crop[i]
	GameState.tap_plot(i)
	if st == "empty":
		Fx.play("plant")
		_pop(s)
	elif st == "ready":
		Fx.play("harvest")
		Fx.burst(self, _center(s), CROP_COLORS[crop_idx])
		_pop(s)
	_refresh_grid()


func _on_drop(from: int, to_slot: Slot) -> void:
	if to_slot.kind == Slot.Kind.SELL:
		var gain := 0
		if from < GameState.board_size and GameState.board[from] != 0:
			var code: int = GameState.board[from]
			var mult: int = GameState.CROPS[GameState.item_crop(code)]["mult"]
			gain = GameState.SELL_PRICE[GameState.item_level(code)] * mult
		GameState.sell_at(from)
		if gain > 0:
			Fx.play("coin")
			Fx.float_text(self, "+%d" % gain, _center(to_slot), GOLD)
		_pop(to_slot)
		return
	if to_slot.lock_state != 0:
		return
	var result := GameState.drop_on_board(from, to_slot.index)
	if result == "merge":
		var target := board_slots[to_slot.index]
		var code: int = GameState.board[to_slot.index]
		_pop(target)
		Fx.play("merge")
		Fx.burst(self, _center(target), CROP_COLORS[GameState.item_crop(code)])
		Fx.float_text(self, "L%d" % GameState.item_level(code), _center(target), Color.WHITE)
	elif result == "need_more":
		_hint("Need %d matching items" % GameState.MERGE_COUNT)


func _on_growth_pressed() -> void:
	var price := GameState.growth_price()
	if price < 0:
		return
	if GameState.buy_growth():
		Fx.play("coin")
		Fx.burst(self, _center(growth_button), GOLD)
	else:
		_hint("Need %d coins" % price)


func _on_board_pressed() -> void:
	var price := GameState.board_price()
	if price < 0:
		return
	if GameState.buy_board():
		Fx.play("coin")
		Fx.burst(self, _center(board_button), GOLD)
	else:
		_hint("Need %d coins" % price)


func _on_upgrades_changed() -> void:
	_refresh_coins()
	_refresh_crops()
	_refresh_grid()
	_refresh_board()
	_refresh_orders()
	_refresh_shop()


# ---------- refresh ----------

func _refresh_coins(_value: int = 0) -> void:
	label.text = "Lv %d   Coins: %d" % [GameState.player_level, GameState.coins]
	xp_bar.max_value = GameState.xp_needed()
	xp_bar.value = GameState.xp


func _refresh_orders() -> void:
	for i in order_buttons.size():
		if i >= GameState.orders.size():
			continue
		var o: Dictionary = GameState.orders[i]
		var crop_name: String = GameState.CROPS[int(o["crop"])]["name"]
		order_buttons[i].text = "%s L%d x%d\n+%dc  +%dxp" % [crop_name, int(o["level"]), int(o["count"]), int(o["reward"]), int(o["xp"])]
		var ok := GameState.can_deliver(i)
		_set_color(order_buttons[i], Color("2e7d32") if ok else Color("4a4f58"))


func _refresh_shop(_value: int = 0) -> void:
	var gp := GameState.growth_price()
	if gp < 0:
		growth_button.text = "Growth MAX"
		_set_color(growth_button, Color("3a3f4a"))
	else:
		growth_button.text = "Growth Lv%d: %d" % [GameState.growth_level, gp]
		_set_color(growth_button, Color("2e7d32") if GameState.coins >= gp else Color("4a4f58"))
	var bp := GameState.board_price()
	if bp < 0:
		board_button.text = "Board MAX"
		_set_color(board_button, Color("3a3f4a"))
	else:
		board_button.text = "Board +5: %d" % bp
		_set_color(board_button, Color("2e7d32") if GameState.coins >= bp else Color("4a4f58"))


func _refresh_crops() -> void:
	for c in crop_buttons.size():
		var crop_name: String = GameState.CROPS[c]["name"]
		if GameState.crop_unlocked(c):
			crop_buttons[c].text = "%s %ds" % [crop_name, GameState.crop_grow_time(c)]
			var shade := 0.0 if c == GameState.selected_crop else 0.55
			_set_color(crop_buttons[c], CROP_COLORS[c].darkened(shade))
		else:
			var need: int = GameState.CROPS[c]["unlock"]
			crop_buttons[c].text = "%s Lv%d" % [crop_name, need]
			_set_color(crop_buttons[c], Color("2a2d34"))


func _refresh_grid() -> void:
	for i in plot_slots.size():
		var s := plot_slots[i]
		var st := GameState.plot_state(i)
		s.crop = -1
		s.is_ready = false
		s.progress = 0.0
		s.caption = ""
		s.lock_state = 0
		match st:
			"locked":
				if i == GameState.next_plot_index():
					s.lock_state = 2
					s.price = GameState.next_plot_price()
				else:
					s.lock_state = 1
			"empty":
				s.caption = "Plant"
			"growing":
				s.crop = GameState.plot_crop[i]
				var total: int = GameState.grow_time(i)
				s.progress = 1.0 - float(GameState.seconds_left(i)) / float(total)
				s.caption = "%ds" % GameState.seconds_left(i)
			"ready":
				s.crop = GameState.plot_crop[i]
				s.is_ready = true
				s.progress = 1.0
		s.queue_redraw()


func _refresh_board() -> void:
	for i in board_slots.size():
		var s := board_slots[i]
		s.lock_state = 1 if i >= GameState.board_size else 0
		var code: int = GameState.board[i]
		if code == 0 or s.lock_state != 0:
			s.crop = -1
		else:
			s.crop = GameState.item_crop(code)
			s.level = GameState.item_level(code)
		s.queue_redraw()
