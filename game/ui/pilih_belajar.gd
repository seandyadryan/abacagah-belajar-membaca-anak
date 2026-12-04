extends "res://scripts/interface.gd"

signal selected(index: int)
signal favorite_toggled(index: int)
signal moved(offset: float)
signal scroll_started
signal back_requested

const CARD := preload("res://ui/category_card.tscn")
const GAP := 14.0
const DRAG_THRESHOLD := 14.0
var cards: Array = []
var strip: Control
var rail: Control
var thumb: Panel
var tally: Label
var cursor_index := -1
var card_width := 190.0
var maximum := 0.0
var offset := 0.0
var pressed := false
var dragging := false
var origin := Vector2.ZERO
var origin_offset := 0.0
var touch_index := -1


func configure(entries: Array, favorites: Dictionary, old_offset: float, bounds: Vector2) -> void:
	setup_theme()
	(heavy as FontVariation).variation_embolden = 0.60
	size = bounds
	var width := size.x
	var height := size.y
	panel(self, Rect2(Vector2.ZERO, size), Color("#fffdf7"), 0)
	_pattern()
	var tab := panel(self, Rect2(width * .5 - 183, 0, 366, 93), Color("#2482b5"), 31)
	var tab_style := tab.get_theme_stylebox("panel") as StyleBoxFlat
	tab_style.corner_radius_top_left = 0
	tab_style.corner_radius_top_right = 0
	words(tab, "Pilih Belajar", Rect2(0, 0, tab.size.x, tab.size.y - 3),
		48, WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	var back := action(self, "←", Rect2(32, 24, 66, 66), func(): back_requested.emit(), Color("#177f79"), 43, WHITE)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := back.get_theme_stylebox(state) as StyleBoxFlat
		style.set_corner_radius_all(33)
	panel(self, Rect2(width - 150, 27, 116, 61), Color("#fbe8ef"), 30)
	image(self, "hati_isi", Rect2(width - 133, 43, 31, 31))
	tally = words(self, "", Rect2(width - 95, 27, 52, 61), 33, Color("#9d2358"), true, HORIZONTAL_ALIGNMENT_CENTER)

	rail = Control.new()
	rail.mouse_filter = Control.MOUSE_FILTER_STOP
	rail.focus_mode = Control.FOCUS_ALL
	rail.clip_contents = true
	var rail_width := width - 2.0 * 41
	var rail_height := minf(height - 223, 478)
	put(self, rail, Rect2(41, (height - rail_height) * .52 + 12, rail_width, rail_height))
	var visible_cards := 6.0
	var pixels := float(get_window().size.x)
	if OS.has_feature("android"):
		pixels = pixels * 160.0 / maxf(160.0, float(DisplayServer.screen_get_dpi()))
	if pixels < 790 or height > width:
		visible_cards = 4.35 if height <= width else 3.30
	card_width = (rail_width + GAP) / visible_cards - GAP
	strip = Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var total_width: float = (card_width + GAP) * entries.size() - GAP
	put(rail, strip, Rect2(0, 0, total_width, rail_height))
	for index in range(entries.size()):
		var card = CARD.instantiate()
		card.position.x = index * (card_width + GAP)
		strip.add_child(card)
		card.configure(entries[index], favorites.has(str(entries[index].id)), Vector2(card_width, rail_height), font, heavy)
		cards.append(card)
	rail.gui_input.connect(_interact)
	maximum = maxf(0, total_width - rail_width)
	var footer := rail.position.y + rail.size.y + 18
	action(self, "‹", Rect2(width * .5 - 207, footer, 58, 58), _page.bind(-1), Color("#e1f5ef"), 34)
	action(self, "›", Rect2(width * .5 + 149, footer, 58, 58), _page.bind(1), Color("#e1f5ef"), 34)
	panel(self, Rect2(width * .5 - 117, footer + 24, 234, 10), Color("#e5eeed"), 5)
	thumb = panel(self, Rect2(width * .5 - 117, footer + 24, 65, 10), Color("#43a3a0"), 5)
	set_scroll(old_offset, false)
	update_tally()
	rail.grab_focus()


func _pattern() -> void:
	var alpha := Color("#84aabc15")
	var row_count := ceili(size.y / 165.0)
	var col_count := ceili(size.x / 168.0)
	var letters := ["A", "b", "c", "D", "e", "G", "i", "K", "m", "N", "O", "s", "u"]
	for row in range(row_count):
		for col in range(col_count):
			var at := Vector2(col * 168.0 + (47 if row % 2 else -22), row * 165.0 - 17)
			var character: String = letters[(row * 5 + col * 3) % letters.size()]
			var glyph := words(self, character, Rect2(at, Vector2(118, 130)), 105, alpha, true, HORIZONTAL_ALIGNMENT_CENTER)
			glyph.pivot_offset = glyph.size * .5
			glyph.rotation_degrees = -14 if col % 2 == 0 else 14


func update_tally() -> void:
	var count := 0
	for card in cards:
		count += int(card.is_favorite)
	tally.text = str(count)


func set_favorite(index: int, enabled: bool) -> void:
	cards[index].set_favorite(enabled)
	update_tally()


func set_scroll(value: float, notify := true) -> void:
	offset = clampf(value, 0, maximum)
	strip.position.x = -offset
	if is_instance_valid(thumb):
		thumb.position.x = size.x * .5 - 117 + 169 * (offset / maximum if maximum > 0.0 else 0.0)
	if notify:
		moved.emit(offset)


func _page(direction: int) -> void:
	scroll_started.emit()
	var step := rail.size.x if size.y <= size.x else rail.size.x * .8
	set_scroll(offset + step * direction)


func _select_at(point: Vector2) -> void:
	if not Rect2(Vector2.ZERO, rail.size).has_point(point):
		return
	var x := point.x + offset
	var index := floori(x / (card_width + GAP))
	var local := Vector2(x - index * (card_width + GAP), point.y)
	if index < 0 or index >= cards.size() or local.x > card_width:
		return
	if cards[index].favorite_rect.has_point(local):
		favorite_toggled.emit(index)
	else:
		selected.emit(index)


func _begin_gesture(point: Vector2) -> void:
	pressed = true
	dragging = false
	origin = point
	origin_offset = offset


func _move_gesture(point: Vector2) -> void:
	var movement := point - origin
	if not dragging and movement.length() < DRAG_THRESHOLD:
		return
	if not dragging:
		scroll_started.emit()
	dragging = true
	set_scroll(origin_offset - movement.x)


func _finish_gesture(point: Vector2, canceled: bool) -> void:
	pressed = false
	if canceled:
		return
	_move_gesture(point)
	if not dragging:
		_select_at(point)


func _input(event: InputEvent) -> void:
	if not is_instance_valid(rail) or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var local := rail.make_input_local(event) as InputEventScreenTouch
		if event.pressed and touch_index == -1 and Rect2(Vector2.ZERO, rail.size).has_point(local.position):
			touch_index = event.index
			get_viewport().set_input_as_handled()
			_begin_gesture(local.position)
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			get_viewport().set_input_as_handled()
			_finish_gesture(local.position, event.canceled)
	elif event is InputEventScreenDrag and event.index == touch_index:
		var local := rail.make_input_local(event) as InputEventScreenDrag
		get_viewport().set_input_as_handled()
		_move_gesture(local.position)


func _interact(event: InputEvent) -> void:
	if event is InputEventMouse and (event.device == InputEvent.DEVICE_ID_EMULATION or touch_index != -1):
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_begin_gesture(event.position)
				elif pressed:
					_finish_gesture(event.position, event.canceled)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
				if event.pressed:
					set_scroll(offset - card_width)
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
				if event.pressed:
					set_scroll(offset + card_width)
	elif event is InputEventMouseMotion and pressed:
		_move_gesture(event.position)
	elif event.is_action_pressed("ui_right"):
		_focus_card(maxi(0, cursor_index + 1))
	elif event.is_action_pressed("ui_left"):
		_focus_card(maxi(0, cursor_index - 1))
	elif event.is_action_pressed("ui_accept") and cursor_index >= 0:
		selected.emit(cursor_index)


func _focus_card(index: int) -> void:
	if cards.is_empty():
		return
	if cursor_index >= 0:
		cards[cursor_index].set_card_focus(false)
	cursor_index = clampi(index, 0, cards.size() - 1)
	var x := cursor_index * (card_width + GAP)
	if x < offset:
		set_scroll(x)
	elif x + card_width > offset + rail.size.x:
		set_scroll(x + card_width - rail.size.x)
	cards[cursor_index].set_card_focus(true)
