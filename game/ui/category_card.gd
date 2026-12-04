extends "res://scripts/interface.gd"

var favorite_rect: Rect2
var heart: TextureRect
var is_favorite := false
var focus_border: Panel


func configure(entry: Dictionary, active: bool, card_size: Vector2, body_font: Font, heading_font: Font) -> void:
	size = card_size
	font = body_font
	heavy = heading_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Color(str(entry.frame))
	var face := Color(str(entry.face))
	var ribbon := Color(str(entry.ribbon))
	var width := size.x
	var height := size.y
	var banner_height := 103.0
	panel(self, Rect2(2, 7, width - 4, height - 7), Color("#2b304322"), 37)
	panel(self, Rect2(0, 0, width, height - 6), frame, 37)
	panel(self, Rect2(9, 9, width - 18, height - 24), face, 30)
	var art_box := Rect2(18, 72, width - 36, height - banner_height - 88)
	if not entry.art.is_empty():
		_art(entry.art, art_box)
	else:
		_letter_stickers(entry.tokens, art_box, frame, ribbon)
	panel(self, Rect2(8, height - banner_height - 12, width - 16, banner_height - 6), ribbon, 27)
	words(self, str(entry.label), Rect2(12, height - banner_height - 9, width - 24, banner_height - 13),
		29 if width >= 172 else 25, WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	favorite_rect = Rect2(width - 64, 11, 52, 52)
	panel(self, favorite_rect, Color("#ffffffee"), 26)
	heart = image(self, "hati_kosong", favorite_rect.grow(-10))
	set_favorite(active)
	focus_border = panel(self, Rect2(1, 1, width - 2, height - 8), Color.TRANSPARENT, 37, ribbon, 4)
	focus_border.hide()


func _art(ids: Array, area: Rect2) -> void:
	var count := ids.size()
	var tile := minf(area.size.x * 0.52, area.size.y / (2.52 if count == 5 else 1.8))
	for i in range(count):
		var row_index := floori(i * .5)
		var cx := area.position.x + area.size.x * (0.25 if i % 2 == 0 else 0.75)
		if i == 4:
			cx = area.get_center().x
		var cy := area.position.y + (float(row_index) + 0.55) * (area.size.y / (3.0 if count == 5 else 2.0))
		panel(self, Rect2(cx - tile * .46, cy - tile * .46, tile * .92, tile * .92), WHITE, roundi(tile * .47))
		image(self, str(ids[i]), Rect2(cx - tile * .5, cy - tile * .5, tile, tile))


func _letter_stickers(items: Array, area: Rect2, frame: Color, ribbon: Color) -> void:
	var columns := 2 if items.size() >= 4 and str(items[0]).length() <= 3 else 1
	var tallest := ceili(float(items.size()) / columns)
	var step := minf(64, area.size.y / maxf(1.0, float(tallest)))
	var top := area.get_center().y - step * float(tallest) * .5
	for i in range(items.size()):
		var center_x := area.get_center().x
		if columns == 2 and not (i == items.size() - 1 and items.size() % 2 == 1):
			center_x = area.position.x + area.size.x * (.26 if i % 2 == 0 else .74)
		var y := top + floorf(float(i) / columns) * step
		var wide := area.size.x * (.50 if columns == 2 else .95)
		var sticker := panel(self, Rect2(center_x - wide * .5, y + 1, wide, step - 6),
			frame.lightened(.37 if i % 2 == 0 else .62), 16, WHITE, 4)
		sticker.pivot_offset = sticker.size * .5
		sticker.rotation = deg_to_rad(-6.0 if i % 2 == 0 else 6.0)
		words(sticker, str(items[i]), Rect2(Vector2.ZERO, sticker.size),
			37 if str(items[i]).length() <= 3 else 27, ribbon.darkened(.22), true, HORIZONTAL_ALIGNMENT_CENTER)


func set_favorite(active: bool) -> void:
	is_favorite = active
	heart.texture = texture("hati_isi" if active else "hati_kosong")


func set_card_focus(active: bool) -> void:
	focus_border.visible = active
