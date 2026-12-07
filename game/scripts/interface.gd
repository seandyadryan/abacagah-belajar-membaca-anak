extends Control

const INK := Color("#20364a")
const MUTED := Color("#4a6370")
const CREAM := Color("#fff5dd")
const PAPER := Color("#fffaf0")
const GREEN := Color("#b8e4cc")
const DEEP_GREEN := Color("#174d46")
const ORANGE := Color("#ec7151")
const GOLD := Color("#ffd37b")
const LILAC := Color("#dacff0")
const BLUE := Color("#c8e8f3")
const WHITE := Color("#ffffff")
const ART := "res://assets/art/"
const FONT_PATH := "res://assets/fonts/AtkinsonHyperlegibleNext.ttf"
const WORLD_COLORS := [GREEN, GOLD, LILAC, BLUE, Color("#f5cec8")]

var stage: Control
var ui_size := Vector2(1280.0, 720.0)
var portrait := false
var font: Font
var heavy: Font
var art_cache: Dictionary = {}


func setup_theme() -> void:
	font = load(FONT_PATH) as Font if ResourceLoader.exists(FONT_PATH) else ThemeDB.fallback_font
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_opentype = {"wght": 800}
	heavy = bold
	var base_theme := Theme.new()
	base_theme.default_font = font
	base_theme.default_font_size = 25
	theme = base_theme


func reset_ui(background: String) -> void:
	if is_instance_valid(stage):
		remove_child(stage)
		stage.queue_free()
	var bounds := get_viewport_rect().size
	var inset := Vector2.ZERO
	var far_inset := Vector2.ZERO
	if OS.has_feature("android"):
		var full := Vector2(DisplayServer.screen_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if full.x > 0.0 and full.y > 0.0 and safe.has_area():
			inset = Vector2(safe.position).max(Vector2.ZERO) * bounds / full
			far_inset = (full - Vector2(safe.end)).max(Vector2.ZERO) * bounds / full
	ui_size = bounds - inset - far_inset
	portrait = ui_size.y > ui_size.x * 1.12
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.position = inset
	stage.size = ui_size
	add_child(stage)
	var wash := ColorRect.new()
	wash.color = CREAM
	put(stage, wash, Rect2(-inset, bounds))
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not background.is_empty():
		image(stage, background, Rect2(-inset, bounds), true)


func put(parent: Control, node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)


func box_style(fill: Color, radius: int, edge := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = edge
	style.set_border_width_all(border)
	style.corner_detail = 12
	return style


func panel(parent: Control, rect: Rect2, fill: Color, radius := 28, edge := Color.TRANSPARENT, border := 0) -> Panel:
	var node := Panel.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box_style(fill, radius, edge, border))
	put(parent, node, rect)
	return node


func texture(id: String) -> Texture2D:
	if art_cache.has(id):
		return art_cache[id]
	var file := ART + id + ".svg"
	if not ResourceLoader.exists(file):
		file = ART + id + ".png"
	var result: Texture2D
	if ResourceLoader.exists(file):
		result = load(file) as Texture2D
	art_cache[id] = result
	return result


func image(parent: Control, id: String, rect: Rect2, cover := false) -> TextureRect:
	var node := TextureRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture = texture(id)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	put(parent, node, rect)
	return node


func words(parent: Control, value: String, rect: Rect2, px: int, color := INK, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var label := Label.new()
	label.text = _fit_lines(value, rect.size.x, px, heavy if bold else font) if wrap else value
	label.clip_text = true
	label.add_theme_font_override("font", heavy if bold else font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(parent, label, rect)
	return label


func _fit_lines(value: String, limit: float, px: int, face: Font) -> String:
	if limit <= 0:
		return value
	var wrapped: PackedStringArray = []
	for paragraph in value.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line.is_empty() else line + " " + word
			if not line.is_empty() and face.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > limit:
				wrapped.append(line)
				line = word
			else:
				line = candidate
		wrapped.append(line)
	return "\n".join(wrapped)


func action(parent: Control, value: String, rect: Rect2, pressed: Callable, fill := PAPER, px := 25, color := INK, disabled := false) -> Button:
	var button := Button.new()
	button.text = value
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", heavy)
	button.add_theme_font_size_override("font_size", px)
	for key in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(key, color)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", box_style(fill, 22, Color("#254b614d"), 2))
	button.add_theme_stylebox_override("hover", box_style(fill.lightened(0.10), 22, DEEP_GREEN, 3))
	button.add_theme_stylebox_override("pressed", box_style(fill.darkened(0.12), 22, DEEP_GREEN, 3))
	button.add_theme_stylebox_override("disabled", box_style(Color("#e8e4d9"), 22, Color("#c1bdb1"), 2))
	var focus := box_style(Color.TRANSPARENT, 22, INK, 4)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	if pressed.is_valid():
		button.pressed.connect(pressed)
	put(parent, button, rect)
	return button


func badge(parent: Control, value: String, rect: Rect2, fill := GREEN, color := DEEP_GREEN, px := 22) -> void:
	panel(parent, rect, fill, int(rect.size.y * 0.5))
	words(parent, value, rect, px, color, true, HORIZONTAL_ALIGNMENT_CENTER)


func section_header(title: String, back: Callable, progress_text := "") -> void:
	var gap := 30.0
	action(stage, "‹  Kembali", Rect2(gap, 24, 160, 60), back)
	if progress_text.is_empty():
		words(stage, title, Rect2(210, 22, ui_size.x - 260, 64), 37, INK, true)
	else:
		badge(stage, title, Rect2(208, 27, 292, 54), CREAM)
		badge(stage, progress_text, Rect2(ui_size.x - 160, 27, 130, 54), CREAM)


func list_scroll(parent: Control, rect: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", box_style(Color.TRANSPARENT, 0))
	put(parent, scroll, rect)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	return list


func row_label(list: VBoxContainer, label: String, px := 24, bold := false) -> Label:
	var scroll := list.get_parent() as Control
	var item := words(list, label, Rect2(0, 0, scroll.size.x - 20, 0), px, INK, bold, HORIZONTAL_ALIGNMENT_LEFT, true)
	item.custom_minimum_size.y = float(px + 10)
	item.max_lines_visible = -1
	return item


func row_action(list: VBoxContainer, label: String, pressed: Callable, fill := WHITE, disabled := false) -> Button:
	var item := action(list, label, Rect2(0, 0, 20, 0), pressed, fill, 25, INK, disabled)
	item.custom_minimum_size.y = 62
	return item


func learner_button(parent: Control, label: String, illustration: String, rect: Rect2, bg: Color, pressed: Callable, is_disabled := false, hidden_text := false) -> Button:
	var card := action(parent, "", rect, pressed, bg, 33, INK, is_disabled)
	card.set_meta("label", label)
	if not illustration.is_empty():
		var image_height := rect.size.y * (0.76 if hidden_text else 0.65)
		image(card, illustration, Rect2(18, 12, rect.size.x - 36, image_height))
		if not hidden_text:
			words(card, label, Rect2(8, image_height + 8, rect.size.x - 16, maxf(28, rect.size.y - image_height - 13)), 34, INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var font_size := 76 if label.length() <= 3 else (52 if label.length() <= 9 else 31)
		for token in label.split(" ", false):
			var span := heavy.get_string_size(token, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if span > rect.size.x - 22:
				font_size = maxi(18, floori(font_size * (rect.size.x - 22) / span))
		words(card, label, Rect2(8, 10, rect.size.x - 16, rect.size.y - 20), font_size, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	return card
