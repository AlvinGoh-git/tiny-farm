class_name FarmView
extends VBoxContainer

signal hint_requested(msg: String)

var crop_buttons: Array[Button] = []
var plot_slots: Array[Slot] = []
var grid: GridContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)

	var crop_row := HBoxContainer.new()
	crop_row.add_theme_constant_override("separation", UiUtil.GAP)
	add_child(crop_row)
	for c in GameData.crop_count():
		var cb := Button.new()
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(_on_crop_pressed.bind(c))
		crop_row.add_child(cb)
		crop_buttons.append(cb)

	grid = GridContainer.new()
	grid.columns = UiUtil.COLS
	grid.add_theme_constant_override("h_separation", UiUtil.GAP)
	grid.add_theme_constant_override("v_separation", UiUtil.GAP)
	add_child(grid)
	for i in GameData.plot_count:
		var s := Slot.new()
		s.kind = Slot.Kind.PLOT
		s.index = i
		s.tapped.connect(_on_plot_tapped)
		grid.add_child(s)
		plot_slots.append(s)

	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(refresh_plots)
	add_child(t)

	GameState.upgrades_changed.connect(_on_upgrades_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh_crops()
	refresh_plots()


func _layout() -> void:
	var ts := UiUtil.tile_size(get_viewport_rect().size)
	for s in plot_slots:
		s.custom_minimum_size = ts


func _on_upgrades_changed() -> void:
	refresh_crops()
	refresh_plots()


func _on_crop_pressed(c: int) -> void:
	if not GameState.crop_unlocked(c):
		hint_requested.emit("Unlocks at level %d" % GameData.crop_unlock(c))
		return
	GameState.selected_crop = c
	refresh_crops()


func _on_plot_tapped(s: Slot) -> void:
	var i := s.index
	var host := UiUtil.host(self)
	if not GameState.plot_unlocked(i):
		if i == GameState.next_plot_index():
			var price := GameState.next_plot_price()
			if GameState.buy_plot():
				UiUtil.pop(s)
				Fx.play("coin")
				Fx.burst(host, UiUtil.center(s), UiUtil.GOLD)
			else:
				hint_requested.emit("Need %d coins" % price)
		return
	var st := GameState.plot_state(i)
	if st == "ready" and GameState.first_empty_slot() == -1:
		hint_requested.emit("Board full! Merge or sell first")
		return
	var crop_idx: int = GameState.plot_crop[i]
	GameState.tap_plot(i)
	if st == "empty":
		Fx.play("plant")
		UiUtil.pop(s)
	elif st == "ready":
		Fx.play("harvest")
		Fx.burst(host, UiUtil.center(s), GameData.crop_color(crop_idx))
		UiUtil.pop(s)
	refresh_plots()


func refresh_crops() -> void:
	for c in crop_buttons.size():
		var crop_name := GameData.crop_name(c)
		if GameState.crop_unlocked(c):
			crop_buttons[c].text = "%s %ds" % [crop_name, GameState.crop_grow_time(c)]
			var shade := 0.0 if c == GameState.selected_crop else 0.55
			UiUtil.set_color(crop_buttons[c], GameData.crop_color(c).darkened(shade))
		else:
			crop_buttons[c].text = "%s Lv%d" % [crop_name, GameData.crop_unlock(c)]
			UiUtil.set_color(crop_buttons[c], Color("2a2d34"))


func refresh_plots() -> void:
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
