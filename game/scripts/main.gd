extends "res://scripts/interface.gd"

const Progress := preload("res://scripts/progress.gd")
const Audio := preload("res://scripts/audio.gd")
const CURRICULUM := "res://data/curriculum.json"
const CATALOG := preload("res://ui/pilih_belajar.tscn")
const TITLES := {
	"listen": "Dengar dan sentuh", "train": "Kereta suku kata", "match": "Kata dan gambar",
	"missing": "Isi bagian kosong", "read": "Baca bersama Giga", "story": "Tebak cerita",
	"guided": "Baca dan tirukan",
}
const STICKERS := ["padi", "topi", "sepeda", "buku", "bunga"]

var store := Progress.new()
var audio := Audio.new()
var curriculum: Dictionary = {}
var worlds: Array = []
var lessons: Array = []
var common: Dictionary = {}
var catalog_data: Dictionary = {}
var categories: Array = []
var category_index := -1
var catalog_menu: Control
var screen := "home"
var world_index := 0
var lesson_index := 0
var step_index := 0
var session_count := 0
var tries := 0
var attempt_mistakes := 0
var options: Array = []
var alternate: Dictionary = {}
var phrase_parts: Array = []
var drag_option: Dictionary = {}
var drag_origin := Vector2.ZERO
var train_destination: Control
var train_wagons: Dictionary = {}
var train_touch_index := -1
var train_touch_dragged := false
var activity_primary: Button
var primary_touch_index := -1
var primary_touch_inside := false
var word_nodes: Array[Button] = []
var mascot: TextureRect
var mascot_tween: Tween
var mascot_pose := "giga"
var result := ""
var feedback_text := ""
var result_option := ""
var block_input := false
var gate_number := 4
var gate_error := false
var jump_world := 0
var song_active := false
var song_lyric := ""
var lyric_label: Label
var paused_by_system := false
var is_demo := false
var skip_intro := false
var intro_ready := false
var intro_progress: ProgressBar


func _ready() -> void:
	setup_theme()
	add_child(audio)
	is_demo = OS.has_feature("editor") and "--capture" in OS.get_cmdline_user_args()
	get_window().size_changed.connect(_on_resize)
	if not is_demo and not skip_intro:
		screen = "loading"
		render()
		_run_intro.call_deferred()
		return
	_load_curriculum()
	_load_profile_and_audio()
	_show_home()
	if is_demo:
		var driver := load("res://qa/capture.gd") as Script
		if driver:
			var capture_node := Node.new()
			capture_node.set_script(driver)
			add_child(capture_node)


func _load_curriculum() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CURRICULUM))
	if parsed is Dictionary:
		curriculum = parsed
	worlds = curriculum.get("worlds", [])
	common = curriculum.get("common", {})
	var catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/categories.json"))
	if catalog is Dictionary:
		catalog_data = catalog
		categories = catalog.get("categories", [])
	for world in worlds:
		lessons.append_array(world.lessons)


func _load_profile_and_audio() -> void:
	if is_demo:
		store.path = "user://kemajuan-demo.json"
		store.profiles = [store.new_profile(0)]
	else:
		store.load_data()
	audio.settings = store.settings
	audio.load_manifest()


func _show_home() -> void:
	open_screen("home")
	if not is_demo and not paused_by_system and str(store.profile().lesson).is_empty():
		audio.set_music("jingle")


func _run_intro() -> void:
	# Let Giga appear before reading the lesson data and saved profile.
	await get_tree().process_frame
	await get_tree().process_frame
	_load_curriculum()
	intro_progress.value = 65
	await get_tree().process_frame
	_load_profile_and_audio()
	intro_ready = true
	render()
	var clip: String = common.get("opening", "")
	var stream := audio.clip(clip)
	var duration := 2.8
	if stream and store.settings.voice and not paused_by_system:
		duration = maxf(duration, stream.get_length() + 0.25)
		audio.speak([clip])
	await get_tree().create_timer(duration).timeout
	_finish_intro()


func _finish_intro() -> void:
	if screen == "loading" and intro_ready:
		_show_home()


func _on_resize() -> void:
	if not is_queued_for_deletion():
		render()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready() and not is_demo:
			paused_by_system = true
			audio.stop_all()
			block_input = false
			song_active = false
			song_lyric = ""
			_reset_word_highlight()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if is_node_ready() and paused_by_system:
			paused_by_system = false
			if screen == "song":
				render()
			else:
				_set_screen_music()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		_go_back()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		_go_back()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(activity_primary) and _handle_primary_touch(event):
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(train_destination):
		return
	if event is InputEventScreenTouch:
		_train_touch(event)
		return
	if event is InputEventScreenDrag and event.index == train_touch_index:
		train_touch_dragged = train_touch_dragged or drag_origin.distance_to(event.position) > 18
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		if train_touch_index != -1 or not _train_option_at(event.position).is_empty() or train_destination.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			return
	if drag_option.is_empty():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var drop := drag_option
		drag_option = {}
		var release: Vector2 = event.position
		if not event.canceled and is_instance_valid(train_destination) and train_destination.get_global_rect().has_point(release) and drag_origin.distance_to(release) > 18:
			get_viewport().set_input_as_handled()
			_place_part(drop)


func _handle_primary_touch(event: InputEvent) -> bool:
	var hit_rect := Rect2(Vector2.ZERO, activity_primary.size)
	if event is InputEventScreenTouch:
		var local := activity_primary.make_input_local(event) as InputEventScreenTouch
		var inside := hit_rect.has_point(local.position)
		if event.pressed and primary_touch_index == -1 and inside:
			primary_touch_index = event.index
			primary_touch_inside = true
			return true
		if not event.pressed and event.index == primary_touch_index:
			primary_touch_index = -1
			if primary_touch_inside and inside and not event.canceled:
				activity_primary.pressed.emit()
			return true
	elif event is InputEventScreenDrag and event.index == primary_touch_index:
		var local := activity_primary.make_input_local(event) as InputEventScreenDrag
		primary_touch_inside = primary_touch_inside and hit_rect.has_point(local.position)
		return true
	return event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION and primary_touch_index != -1


func _train_option_at(point: Vector2) -> Dictionary:
	for wagon in train_wagons:
		if not wagon.disabled and wagon.get_global_rect().has_point(point):
			return train_wagons[wagon]
	return {}


func _train_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		var option := _train_option_at(event.position)
		if train_touch_index == -1 and not block_input and not option.is_empty():
			train_touch_index = event.index
			train_touch_dragged = false
			drag_option = option
			drag_origin = event.position
			get_viewport().set_input_as_handled()
	elif event.index == train_touch_index:
		var option := drag_option
		drag_option = {}
		train_touch_index = -1
		get_viewport().set_input_as_handled()
		if event.canceled or option.is_empty():
			return
		var moved := train_touch_dragged or drag_origin.distance_to(event.position) > 18
		var tapped := not moved and _train_option_at(event.position) == option
		var dropped := moved and train_destination.get_global_rect().has_point(event.position)
		if tapped or dropped:
			_place_part(option)


func _go_back() -> void:
	match screen:
		"home": pass
		"loading": _finish_intro()
		"activity", "reward": _leave_activity()
		"catalog": _close_catalog()
		"break", "world", "collection", "song": open_screen("map")
		"privacy", "jump", "erase", "profiles", "jump_lessons": open_screen("parents")
		_: open_screen("home")


func open_screen(page: String) -> void:
	audio.stop_voice()
	drag_option = {}
	train_touch_index = -1
	block_input = false
	if screen == "song" and page != "song":
		_stop_song()
	screen = page
	render()
	_set_screen_music()


func _set_screen_music() -> void:
	if paused_by_system:
		return
	if screen in ["map", "world", "collection", "reward", "break"]:
		audio.set_music("kampung")
	elif screen == "activity" and not lessons.is_empty():
		audio.set_music("" if current_step().kind == "listen" else "kampung")
	elif screen != "song":
		audio.set_music("")


func render() -> void:
	if mascot_tween and mascot_tween.is_running():
		mascot_tween.kill()
	var backdrop := "village"
	if screen in ["activity", "world", "reward", "break"] and not worlds.is_empty():
		backdrop = str(worlds[world_index].get("art", "village"))
	reset_ui(backdrop)
	mascot = null
	word_nodes.clear()
	train_destination = null
	train_wagons.clear()
	activity_primary = null
	primary_touch_index = -1
	match screen:
		"loading": _loading_view()
		"home": _home()
		"catalog": _catalog_view()
		"map": _map()
		"world": _world(false)
		"activity": _activity()
		"reward": _reward(false)
		"break": _reward(true)
		"collection": _collection()
		"song": _song()
		"gate": _gate()
		"parents": _parents()
		"profiles": _profiles()
		"jump": _jump()
		"jump_lessons": _world(true)
		"privacy": _privacy()
		"erase": _erase()


func _loading_view() -> void:
	var width := ui_size.x
	var height := ui_size.y
	var frame := Rect2(maxf(25, width * 0.075), height * 0.125, width * 0.85, height * 0.73)
	if portrait:
		frame = Rect2(width * 0.065, height * 0.09, width * 0.87, height * 0.82)
	panel(stage, frame.grow(7), Color("#28456523"), 50)
	panel(stage, frame, PAPER, 46, WHITE, 4)
	var art := Rect2(frame.position + Vector2(30, 28), Vector2(frame.size.x * 0.45 - 34, frame.size.y - 56))
	var copy := Rect2(frame.position + Vector2(frame.size.x * 0.49, 34),
		Vector2(frame.size.x * 0.48 - 14, frame.size.y - 68))
	if portrait:
		art = Rect2(frame.position + Vector2(24, 24), Vector2(frame.size.x - 48, frame.size.y * 0.44))
		copy = Rect2(frame.position + Vector2(31, frame.size.y * 0.52), Vector2(frame.size.x - 62, frame.size.y * 0.43))
	panel(stage, art, Color("#e8dcf6"), 36)
	var glow := minf(art.size.x, art.size.y) * 0.78
	panel(stage, Rect2(art.get_center() - Vector2.ONE * glow * 0.5, Vector2.ONE * glow), Color("#fff6dc"), ceili(glow))
	image(stage, "giga_greet", art.grow(-18))
	badge(stage, "A a", Rect2(art.position + Vector2(15, 19), Vector2(89, 51)), GOLD, INK, 29)
	badge(stage, "bi", Rect2(art.end - Vector2(79, 69), Vector2(64, 49)), GREEN, DEEP_GREEN, 29)
	words(stage, "ABACAGAH", Rect2(copy.position, Vector2(copy.size.x, 35)), 22, DEEP_GREEN, true)
	words(stage, "Hai, aku Giga!", Rect2(copy.position + Vector2(0, 40), Vector2(copy.size.x, 76)),
		clampi(int(copy.size.x * .115), 28, 59), INK, true)
	var message := "Kita belajar satu bunyi dulu.\nKalau belum bisa, kita coba lagi bersama."
	words(stage, message, Rect2(copy.position + Vector2(0, 125), Vector2(copy.size.x, 105)),
		clampi(int(copy.size.x * .064), 19, 29), MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true)
	var footer := Vector2(copy.position.x, maxf(copy.position.y + 240, copy.end.y - 86))
	intro_progress = ProgressBar.new()
	intro_progress.show_percentage = false
	intro_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_progress.add_theme_stylebox_override("background", box_style(Color("#e1ebea"), 8))
	intro_progress.add_theme_stylebox_override("fill", box_style(Color("#23867b"), 8))
	put(stage, intro_progress, Rect2(footer, Vector2(copy.size.x, 13)))
	intro_progress.value = 100 if intro_ready else 18
	if intro_ready:
		action(stage, "Ayo mulai  ›", Rect2(footer + Vector2(0, 21), Vector2(minf(225, copy.size.x), 52)),
			_finish_intro, DEEP_GREEN, 24, WHITE)
	else:
		words(stage, "Menyiapkan Kampung Kata…", Rect2(footer + Vector2(0, 19), Vector2(copy.size.x, 38)), 22, MUTED)


func _home() -> void:
	var width := ui_size.x
	var height := ui_size.y
	var edge := maxf(36, (width - 1420) * 0.5)
	panel(stage, Rect2(20, 18, width - 40, 76), Color("#fff5dded"), 28)
	badge(stage, "KAMPUNG KATA", Rect2(36, 31, 196, 50), DEEP_GREEN, WHITE, 21)
	action(stage, "♪  Nyanyikan", Rect2(width - 542, 28, 170, 55), func(): open_screen("song"), GREEN, 23)
	action(stage, "Suara " + ("✓" if store.settings.voice else "×"), Rect2(width - 364, 28, 136, 55), _toggle_home_voice, PAPER, 23)
	action(stage, "Orang Tua", Rect2(width - 218, 28, 170, 55), _enter_gate, PAPER, 23)
	var left_w := minf(650, width * 0.52)
	var hero_x := edge + 12
	var hero_y := (height - 430.0) * 0.48 + 44.0
	var hero_h := 447.0
	var g := Rect2(width * 0.54, (height - 500) * 0.66, minf(width * 0.42, 620), 500)
	var alignment := HORIZONTAL_ALIGNMENT_LEFT
	var safe_top := 24.0
	if portrait:
		hero_x = 70
		left_w = width - 140
		hero_y = height * 0.45
		hero_h = 510
		g = Rect2(width * 0.1, height * 0.075, width * 0.8, height * 0.37)
		alignment = HORIZONTAL_ALIGNMENT_CENTER
		safe_top = 49
	panel(stage, Rect2(hero_x, hero_y, left_w, hero_h), Color("#fff5ddf7"), 38, Color("#fffcf3"), 3)
	var inner := hero_x + 35.0
	var content_w := left_w - 70.0
	words(stage, "Belajar membaca", Rect2(inner, hero_y + safe_top, content_w, 38), 27, DEEP_GREEN, true, alignment)
	words(stage, "Abacagah", Rect2(inner - 2, hero_y + safe_top + 28, content_w + 4, 115), 86 if left_w >= 610 else 72, INK, true, alignment)
	words(stage, "Bermain bunyi, merangkai kata,\ndan membaca cerita bersama Giga.", Rect2(inner, hero_y + safe_top + 139, content_w, 73), 29, MUTED, false, alignment, true)
	action(stage, "▶  Mulai Belajar", Rect2(inner, hero_y + safe_top + 231, content_w, 86), _open_catalog, DEEP_GREEN, 37, WHITE)
	action(stage, "Jelajahi Kampung", Rect2(inner, hero_y + safe_top + 329, content_w, 61), func(): open_screen("map"), GOLD, 26)
	mascot = image(stage, "giga_greet", g)
	var tag := Rect2(g.get_center().x - 98, minf(height - 65, g.end.y - 28), 196, 49)
	badge(stage, "Hai, aku Giga!", tag, GOLD, INK, 22)


func _toggle_home_voice() -> void:
	_set_setting("voice", not store.settings.voice)
	if store.settings.voice:
		audio.speak([common.get("welcome", "")])


func _open_catalog(say_hello := true) -> void:
	category_index = -1
	open_screen("catalog")
	if say_hello:
		audio.speak([catalog_data.get("welcome", "")])


func _close_catalog() -> void:
	if not is_demo:
		store.save()
	open_screen("home")


func _catalog_view() -> void:
	var menu = CATALOG.instantiate()
	menu.selected.connect(_start_category)
	menu.favorite_toggled.connect(_toggle_category_favorite)
	menu.moved.connect(_remember_catalog_scroll)
	menu.back_requested.connect(_close_catalog)
	menu.scroll_started.connect(func(): audio.effect("tap"))
	stage.add_child(menu)
	catalog_menu = menu
	var profile := store.profile()
	menu.configure(categories, profile.favorites, float(profile.catalog_scroll), ui_size)


func _remember_catalog_scroll(offset: float) -> void:
	store.profile().catalog_scroll = offset


func _toggle_category_favorite(index: int) -> void:
	var key: String = categories[index].id
	var favorites: Dictionary = store.profile().favorites
	var enabled := not favorites.has(key)
	if enabled:
		favorites[key] = true
	else:
		favorites.erase(key)
	catalog_menu.set_favorite(index, enabled)
	audio.effect("tap")
	if not is_demo:
		store.save()


func _start_category(index: int) -> void:
	if index < 0 or index >= categories.size():
		return
	category_index = index
	var category: Dictionary = categories[index]
	var practice: Dictionary = category.lesson
	world_index = int(category.world)
	step_index = clampi(int(store.profile().category_steps.get(category.id, 0)), 0, practice.steps.size() - 1)
	if not is_demo:
		store.save()
	prepare_step()
	open_screen("activity")
	audio.effect("tap")
	_narrate_prompt([category.voice])


func _active_lesson() -> Dictionary:
	if category_index >= 0:
		return categories[category_index].lesson
	return lessons[lesson_index]


func _start_home() -> void:
	if lessons.is_empty():
		return
	var p := store.profile()
	var saved := _lookup(str(p.lesson))
	if saved >= 0:
		start_lesson(saved, true)
		return
	for i in range(lessons.size()):
		if not p.completed.has(lessons[i].id) and _unlocked(i):
			start_lesson(i, false)
			return
	open_screen("map")


func _map() -> void:
	section_header("Kampung Kata", func(): open_screen("home"))
	var width := ui_size.x
	var cols := 2 if portrait else 5
	var margin := 34.0
	var gap := 17.0
	var card_w := (width - 2 * margin - (cols - 1) * gap) / cols
	var card_h := minf(420, (ui_size.y - 280) / 3.0) if portrait else minf(345, ui_size.y - 285)
	var y := (ui_size.y - (3 * card_h + 2 * gap)) * 0.46 if portrait else (ui_size.y - card_h) * 0.48
	for index in range(worlds.size()):
		var data: Dictionary = worlds[index]
		var col := index % cols
		var row := floori(float(index) / cols)
		var x := margin + col * (card_w + gap)
		var card := action(stage, "", Rect2(x, y + row * (card_h + gap), card_w, card_h), _open_world.bind(index), WORLD_COLORS[index])
		var completed := 0
		for item in data.lessons:
			completed += int(store.profile().completed.has(item.id))
		image(card, str(data.art), Rect2(9, 13, card_w - 18, card_h * 0.51), true).clip_contents = true
		words(card, str(data.title), Rect2(9, card_h * 0.57, card_w - 18, 50), 28 if portrait else 25, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)
		badge(card, "%s / %s" % [completed, data.lessons.size()], Rect2(card_w / 2.0 - 44, card_h - 57, 88, 39), PAPER, DEEP_GREEN, 20)
	var bottom := ui_size.y - 84
	action(stage, "Lanjutkan Pelajaran", Rect2((width - 268) * .5, bottom, 268, 62), _start_home, DEEP_GREEN, 24, WHITE)
	action(stage, "★  Buku Stiker", Rect2(margin, bottom, 235, 62), func(): open_screen("collection"), GOLD)
	action(stage, "♪  Ayo Bernyanyi", Rect2(width - margin - 272, bottom, 272, 62), func(): open_screen("song"), GREEN)


func _open_world(index: int) -> void:
	world_index = index
	open_screen("world")


func _world(parent_mode: bool) -> void:
	var owner := jump_world if parent_mode else world_index
	var world: Dictionary = worlds[owner]
	var back := func(): open_screen("jump") if parent_mode else open_screen("map")
	section_header(str(world.title), back)
	var area := Rect2(34, 109, ui_size.x - 68, ui_size.y - 140)
	panel(stage, area, Color("#fff5dded"), 30)
	var list := list_scroll(stage, area.grow(-20))
	if not str(world.get("subtitle", "")).is_empty():
		row_label(list, str(world.subtitle), 24)
	for i in range(world.lessons.size()):
		var item: Dictionary = world.lessons[i]
		var global_index := _lookup(str(item.id))
		var unlocked := parent_mode or _unlocked(global_index)
		var mark := "✓  " if store.profile().completed.has(item.id) else ("" if unlocked else "•  Terkunci   ")
		var method := _parent_start.bind(global_index) if parent_mode else start_lesson.bind(global_index, true)
		row_action(list, "%s%d. %s" % [mark, i + 1, item.title], method, WORLD_COLORS[owner], not unlocked)


func _lookup(id: String) -> int:
	for i in range(lessons.size()):
		if str(lessons[i].id) == id:
			return i
	return -1


func _unlocked(index: int) -> bool:
	if index < 0 or index >= lessons.size():
		return false
	var p := store.profile()
	return index <= int(p.override) or p.completed.has(lessons[index].id) or p.completed.has(str(lessons[index].get("prerequisite", "")))


func start_lesson(index: int, resume: bool = true) -> void:
	if not _unlocked(index):
		return
	category_index = -1
	var p := store.profile()
	lesson_index = index
	var count := 0
	for i in range(worlds.size()):
		count += worlds[i].lessons.size()
		if index < count:
			world_index = i
			break
	var lesson: Dictionary = lessons[index]
	step_index = clampi(int(p.step), 0, lesson.steps.size() - 1) if resume and p.lesson == lesson.id else 0
	session_count = 0
	p.lesson = lesson.id
	p.step = step_index
	if not is_demo:
		store.save()
	prepare_step()
	open_screen("activity")
	var greeting: Array = []
	if index == 0 and step_index == 0 and not p.completed.has(lesson.id):
		greeting.append(common.get("welcome", ""))
	_narrate_prompt(greeting)


func current_step() -> Dictionary:
	return alternate if not alternate.is_empty() else _active_lesson().steps[step_index]


func prepare_step() -> void:
	alternate = {}
	tries = 0
	attempt_mistakes = 0
	result = ""
	feedback_text = ""
	result_option = ""
	block_input = false
	mascot_pose = "giga"
	_reset_options()


func _reset_options() -> void:
	options = current_step().get("options", []).duplicate(true)
	if not is_demo:
		options.shuffle()
	phrase_parts.clear()
	drag_option = {}
	train_touch_index = -1


func _pose(id: String, animate := false) -> void:
	mascot_pose = id
	if not is_instance_valid(mascot):
		return
	mascot.texture = texture(id)
	if not animate or not store.settings.motion:
		return
	if mascot_tween and mascot_tween.is_running():
		mascot_tween.kill()
	mascot.rotation = 0.0
	mascot.scale = Vector2.ONE
	mascot.pivot_offset = mascot.size * 0.5
	mascot_tween = create_tween()
	mascot_tween.tween_property(mascot, "scale", Vector2(1.045, 0.97), 0.14)
	mascot_tween.tween_property(mascot, "scale", Vector2.ONE, 0.20)


func _narrate_prompt(prefix: Array = []) -> void:
	var item := current_step()
	_reset_word_highlight()
	var ids := prefix.duplicate()
	ids.append(item.get("voice", ""))
	if item.kind == "guided":
		_pose("giga_listen", true)
		audio.speak(ids, Callable(), _play_guided)
	elif (item.kind == "read" or (item.kind == "story" and item.lines.size() == 1)) and not item.get("lines", []).is_empty():
		_pose("giga_listen", true)
		audio.speak(ids, Callable(), _read_aloud)
	else:
		if item.has("stimulus"):
			ids.append(item.stimulus)
		_pose("giga_listen", true)
		audio.speak(ids, Callable(), func(): _pose("giga"), item.kind == "listen")


func _read_aloud() -> void:
	if screen != "activity":
		return
	var item := current_step()
	var ids: Array = []
	for line in item.get("lines", []):
		for term in line.get("words", []):
			ids.append(str(term.voice))
	if ids.is_empty():
		for line in item.get("lines", []):
			ids.append(str(line.voice))
	_pose("giga_listen", true)
	audio.speak(ids, _highlight_word, func():
		_reset_word_highlight()
		_pose("giga")
		if item.kind == "story" and item.lines.size() > 1:
			audio.speak([item.voice])
	)


func _highlight_word(index: int) -> void:
	for i in range(word_nodes.size()):
		var button := word_nodes[i]
		if is_instance_valid(button):
			button.add_theme_stylebox_override("normal", box_style(GOLD if i == index else Color.TRANSPARENT, 13))


func _reset_word_highlight() -> void:
	_highlight_word(-1)


func _tap_word(index: int, id: String) -> void:
	audio.effect("tap")
	_pose("giga_listen", true)
	audio.speak([id], func(_cue: int): _highlight_word(index), func():
		_reset_word_highlight()
		_pose("giga")
	)


func _play_guided() -> void:
	if screen != "activity" or current_step().kind != "guided":
		return
	var item := current_step()
	_pose("giga_listen", true)
	audio.speak(item.sequence, func(cue: int):
		_highlight_word(int(item.highlights[cue]) if cue >= 0 else -1)
	, func():
		_reset_word_highlight()
		_pose("giga")
	, true, float(item.gap))


func _tap_segment(index: int) -> void:
	var data := current_step()
	var cue := -1
	for candidate in range(data.highlights.size()):
		if int(data.highlights[candidate]) == index:
			cue = candidate
			break
	if cue == -1:
		if not data.joined:
			return
		cue = 0
	var highlight: int = int(data.highlights[cue])
	audio.effect("tap")
	audio.speak([data.sequence[cue]], func(_at: int): _highlight_word(highlight), _reset_word_highlight, true)


func _guided(data: Dictionary, rect: Rect2) -> void:
	var area := rect
	if not str(data.get("art", "")).is_empty():
		var picture_width := rect.size.x * .24
		image(stage, str(data.art), Rect2(rect.end.x - picture_width, rect.position.y + 12, picture_width, rect.size.y - 24))
		area.size.x -= picture_width + 12
	var tiles: Array = data.segments
	var joined: bool = data.joined
	var height := minf(133, area.size.y - 20)
	var y := area.get_center().y - height * .5
	var font_px := 62 if tiles.size() <= 3 else 43
	var widths: Array[float] = []
	var full := 0.0
	var gap := 0.0 if joined else 12.0
	for segment in tiles:
		var measured := heavy.get_string_size(str(segment), HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
		var tile_width := measured + 4 if joined else (area.size.x - gap * (tiles.size() - 1)) / tiles.size()
		widths.append(tile_width)
		full += tile_width + gap
	var x := area.get_center().x - (full - gap) * .5
	panel(stage, Rect2(area.position.x, y - 13, area.size.x, height + 26), LILAC, 26)
	for index in range(tiles.size()):
		var button := action(stage, str(tiles[index]), Rect2(x, y, widths[index], height),
			_tap_segment.bind(index), Color.TRANSPARENT, font_px)
		button.add_theme_stylebox_override("normal", box_style(Color.TRANSPARENT, 13))
		word_nodes.append(button)
		x += widths[index] + gap


func _activity() -> void:
	var current_lesson := _active_lesson()
	var data := current_step()
	var accent: Color = WORLD_COLORS[world_index]
	var width := ui_size.x
	var height := ui_size.y
	var activity_title := str(categories[category_index].title if category_index >= 0 else worlds[world_index].title)
	var progress := "%d / %d" % [step_index + 1, current_lesson.steps.size()]
	if category_index >= 0:
		var number := int(current_lesson.steps[step_index].get("question_number", 0))
		progress = "%d / %d" % [number, int(current_lesson.question_count)] if number > 0 else "Pengenalan"
	section_header(activity_title, _leave_activity, progress)
	var card := Rect2(width * 0.29, 97, width * 0.71 - 31, height - 188)
	var mascot_rect := Rect2(16, height * 0.36, width * 0.28, height * 0.53)
	if portrait:
		card = Rect2(30, height * 0.28, width - 60, height * 0.66 - 54)
		mascot_rect = Rect2(width * 0.3, 93, width * 0.40, height * 0.25 - 60)
	mascot = image(stage, mascot_pose, mascot_rect)
	panel(stage, card, PAPER, 34, Color("#ffffff"), 3)
	var x := card.position.x + 24
	var y := card.position.y + 20
	var w := card.size.x - 48
	var h := card.size.y - 39
	var title: String = TITLES.get(data.kind, "")
	badge(stage, title, Rect2(x, y, minf(243, w * 0.42), 38), accent, INK, 20)
	var speaker := "▶  Putar bacaan" if data.kind in ["story", "read", "guided"] else "▶  Dengar ulang"
	action(stage, speaker, Rect2(x + w - 209, y - 5, 209, 55), _replay, GREEN, 23)
	var prompt := str(data.prompt)
	if data.get("reveal_art", false) and tries > 0 and not str(data.get("art", "")).is_empty():
		image(stage, str(data.art), Rect2(x + w - 146, y + 50, 142, 105))
	words(stage, prompt, Rect2(x, y + 52, w - (150 if data.get("reveal_art", false) and tries > 0 else 0), 79), 40 if prompt.length() < 40 else 31, INK, true, HORIZONTAL_ALIGNMENT_LEFT, true)
	var body := Rect2(x, y + 143, w, h - 143)
	var show_confirm: bool = result.is_empty() and data.kind in ["read", "guided"] and options.is_empty()
	var next_width := minf(320, w)
	var next_rect := Rect2(roundf(card.get_center().x - next_width * .5), roundf(card.end.y - 82), next_width, 68)
	var feedback := Rect2(x, next_rect.position.y - 48, w, 40)
	if result == "correct" or show_confirm:
		var end_y := feedback.position.y if result == "correct" else next_rect.position.y
		body.size.y = end_y - body.position.y - 8
	match str(data.kind):
		"train": _train(data, body)
		"guided": _guided(data, body)
		"read", "story": _reading(data, body)
		_: _choice_layout(data, body)
	var bottom := height - 88
	var later_x := minf(30, width * .04)
	var later_width := minf(180, width * .22)
	action(stage, "Lanjut nanti", Rect2(later_x, bottom + 6, later_width, 52), _leave_activity, PAPER, 23)
	if result == "retry":
		var left := later_x + later_width + 14
		_activity_feedback(Rect2(left, bottom, width - left - 30, 56), GOLD)
	if result == "correct":
		_activity_feedback(feedback, GREEN)
		activity_primary = action(stage, "Lanjut  ›", next_rect, _after_correct, DEEP_GREEN, 30, WHITE)
	elif show_confirm:
		activity_primary = action(stage, "Sudah dengar  ✓" if data.kind == "guided" else "Sudah baca  ✓", next_rect, _confirm_read, DEEP_GREEN, 24, WHITE)


func _activity_feedback(rect: Rect2, color: Color) -> void:
	panel(stage, rect, color, 16)
	words(stage, feedback_text, rect.grow(-5), 21, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)


func _replay() -> void:
	if block_input:
		return
	if result == "correct":
		audio.speak([current_step().get("target_voice", current_step().get("feedback_voice", ""))])
	elif current_step().kind in ["story", "read"]:
		_read_aloud()
	else:
		_narrate_prompt()


func _choice_layout(data: Dictionary, rect: Rect2) -> void:
	var content := rect
	var has_art: bool = not str(data.get("art", "")).is_empty() and not data.get("reveal_art", false)
	if has_art:
		var picture_w := rect.size.x * 0.24
		image(stage, str(data.art), Rect2(rect.position.x, rect.position.y + 4, picture_w, rect.size.y - 15))
		content.position.x += picture_w + 10
		content.size.x -= picture_w + 10
	if options.is_empty():
		return
	var card_h := minf(253, content.size.y - 12)
	content.position.y += (content.size.y - card_h) * 0.42
	content.size.y = card_h
	_draw_options(data, content)


func _draw_options(data: Dictionary, rect: Rect2) -> void:
	var count := options.size()
	if count == 0:
		return
	var gap := 12.0
	var card_width := (rect.size.x - gap * (count - 1)) / count
	for i in range(count):
		var option: Dictionary = options[i]
		var key := str(option.id)
		var correct := result == "correct" and key == str(data.answer)
		var marked := key == result_option and result != "correct"
		var base: Color = GREEN if correct else (GOLD if marked else [BLUE, LILAC, GOLD][i % 3])
		var show_picture := not str(option.get("art", "")).is_empty()
		var graphic := str(option.get("art", ""))
		var card := learner_button(stage, str(option.label), graphic,
			Rect2(rect.position.x + (card_width + gap) * i, rect.position.y, card_width, rect.size.y),
			base, _choose.bind(key), false, (data.kind == "story" or data.get("hide_option_labels", false)) and show_picture)
		if correct:
			badge(card, "✓", Rect2(card_width - 49, 8, 39, 34), DEEP_GREEN, WHITE, 22)
		elif marked:
			badge(card, "↻", Rect2(card_width - 48, 8, 37, 33), PAPER, INK, 22)


func _train(data: Dictionary, rect: Rect2) -> void:
	var parts: Array = data.get("parts", [])
	if parts.is_empty():
		return
	var board := rect
	var artwork := str(data.get("art", ""))
	if not artwork.is_empty():
		var picture_width := rect.size.x * 0.24
		var picture := Rect2(rect.end.x - picture_width, rect.position.y, picture_width, rect.size.y - 10)
		panel(stage, picture, CREAM, 28)
		image(stage, artwork, picture.grow(-10))
		board.size.x -= picture_width + 14
	var target := Rect2(board.position, Vector2(board.size.x, minf(board.size.y * 0.37, 106)))
	train_destination = panel(stage, target, GREEN, 22)
	var slot_gap := 9.0
	var slot_width := (target.size.x - 20 - slot_gap * (parts.size() - 1)) / parts.size()
	for index in range(parts.size()):
		var placed := index < phrase_parts.size()
		var tile := Rect2(10 + index * (slot_width + slot_gap), 9, slot_width, target.size.y - 18)
		panel(train_destination, tile, DEEP_GREEN if placed else PAPER, 16,
			DEEP_GREEN if index == phrase_parts.size() else Color.TRANSPARENT, 2)
		words(train_destination, str(phrase_parts[index]) if placed else "___", tile, 35,
			WHITE if placed else MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	var slot := Rect2(board.position.x, target.end.y + 14, board.size.x, board.end.y - target.end.y - 23)
	var gap := 12.0
	var w := (slot.size.x - gap * (options.size() - 1)) / maxf(1, options.size())
	for i in range(options.size()):
		var option: Dictionary = options[i]
		var label := str(option.label)
		var measured := heavy.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		var font_size := clampi(floori((w - 18.0) * 64.0 / maxf(measured, 1.0)), 20, 64)
		var card := action(stage, label, Rect2(slot.position.x + i * (w + gap), slot.position.y, w, slot.size.y),
			_place_part.bind(option), LILAC, font_size, INK, result == "correct")
		card.set_meta("label", label)
		train_wagons[card] = option
		card.gui_input.connect(_start_drag.bind(option, card))


func _start_drag(event: InputEvent, option: Dictionary, card: Button) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if result != "correct" and not block_input:
			drag_option = option
			drag_origin = card.get_global_transform_with_canvas() * event.position


func _place_part(option: Dictionary) -> void:
	if screen != "activity" or result == "correct" or block_input:
		return
	var data := current_step()
	var parts: Array = data.parts
	var addition := str(option.label)
	if phrase_parts.size() >= parts.size():
		return
	if addition != str(parts[phrase_parts.size()]):
		_wrong(addition, str(option.get("voice", "")))
		return
	phrase_parts.append(addition)
	audio.effect("connect")
	if phrase_parts.size() == parts.size():
		_correct("")
	else:
		result = ""
		render()
		var part_voices: Array = data.get("part_voices", [])
		if part_voices.size() >= phrase_parts.size():
			audio.speak([part_voices[phrase_parts.size() - 1]])


func _reading(data: Dictionary, rect: Rect2) -> void:
	var lines: Array = data.get("lines", [])
	var has_choices := not options.is_empty()
	var has_art: bool = not str(data.get("art", "")).is_empty()
	var line_height := minf(61, (rect.size.y - (99 if has_choices else 15)) / maxf(1, lines.size()))
	var line_w := rect.size.x * (0.77 if has_art else 1.0)
	var total_height: float = line_height * lines.size()
	panel(stage, Rect2(rect.position.x, rect.position.y, rect.size.x, total_height + 9), Color("#f5edfc"), 17)
	var reading_y := rect.position.y + 5
	for line in lines:
		var terms: Array = line.get("words", [])
		var word_spacing := 6.0
		var base_size := mini(34 if line.text.length() < 29 else 28, floori(line_height * .82))
		var length := 0.0
		var sizes: Array[float] = []
		for term in terms:
			var word_s := font.get_string_size(str(term.text), HORIZONTAL_ALIGNMENT_LEFT, -1, base_size).x + 15
			sizes.append(word_s)
			length += word_s + word_spacing
		var ratio := minf(1, (line_w - 23) / maxf(1, length))
		var word_x := rect.position.x + 13
		for i in range(terms.size()):
			var term: Dictionary = terms[i]
			var cell := action(stage, str(term.text), Rect2(word_x, reading_y, sizes[i] * ratio, line_height - 4),
				_tap_word.bind(word_nodes.size(), str(term.voice)), Color.TRANSPARENT, maxi(20, int(base_size * ratio)))
			cell.add_theme_stylebox_override("normal", box_style(Color.TRANSPARENT, 13))
			cell.add_theme_stylebox_override("hover", box_style(Color("#ffebb5"), 13))
			word_nodes.append(cell)
			word_x += sizes[i] * ratio + word_spacing
		if terms.is_empty():
			words(stage, str(line.text), Rect2(word_x, reading_y, line_w - 16, line_height), base_size, INK, true)
		reading_y += line_height
	if has_art:
		image(stage, str(data.art), Rect2(rect.position.x + line_w, rect.position.y, rect.size.x - line_w, total_height + 7))
	if has_choices:
		var option_top := reading_y + 16
		_draw_options(data, Rect2(rect.position.x, option_top, rect.size.x, rect.end.y - option_top))


func _choose(id: String) -> void:
	if block_input or result == "correct":
		return
	_reset_word_highlight()
	audio.effect("tap")
	if id == str(current_step().answer):
		_correct(id)
	else:
		var choice_voice := ""
		if current_step().get("speak_choice", false):
			for option in options:
				if option.id == id:
					choice_voice = str(option.get("voice", ""))
					break
		_wrong(id, choice_voice)


func _confirm_read() -> void:
	if not block_input and result != "correct":
		_correct("")


func _wrong(id: String, choice_voice := "") -> void:
	var item := current_step()
	tries += 1
	attempt_mistakes += 1
	var profile := store.profile()
	var mistake_key: String = "%s/%d" % [_active_lesson().id, step_index]
	var row: Dictionary = profile.mistakes.get(mistake_key, {"count": 0, "target": str(item.get("target", item.prompt)), "lesson": str(_active_lesson().title)})
	row.count = int(row.count) + 1
	profile.mistakes[mistake_key] = row
	if not is_demo:
		store.save()
	result = "retry"
	result_option = id
	feedback_text = str(item.get("hint", "Dengar lagi, lalu coba sekali lagi."))
	mascot_pose = "giga_show" if tries >= 2 else "giga_think"
	render()
	_pose(mascot_pose, true)
	if tries >= 2 and alternate.is_empty() and not (category_index >= 0 and item.kind == "train"):
		block_input = true
		var lesson_before := lesson_index
		var step_before := step_index
		var revision := tries
		var cues: Array = [item.get("hint_voice", ""), item.get("target_voice", "")] if choice_voice.is_empty() else [choice_voice, item.get("hint_voice", "")]
		audio.speak(cues, Callable(), func():
			if screen == "activity" and lesson_index == lesson_before and step_index == step_before and tries == revision:
				alternate = _retry_step(item, id)
				tries = 0
				result = ""
				block_input = false
				_reset_options()
				render()
				_narrate_prompt()
		, item.kind == "listen")
	else:
		var cues: Array = [common.get("retry", ""), item.get("hint_voice", "")]
		if not choice_voice.is_empty():
			cues.push_front(choice_voice)
		audio.speak(cues, Callable(), Callable(), item.kind == "listen")


func _retry_step(item: Dictionary, missed: String) -> Dictionary:
	if item.has("retry"):
		return item.retry
	if category_index < 0:
		for i in range(step_index - 1, -1, -1):
			var previous: Dictionary = _active_lesson().steps[i]
			if previous.kind == item.kind and previous.target != item.target:
				return previous
	var practice := item.duplicate(true)
	if item.kind != "train" and practice.options.size() > 2:
		practice.options = practice.options.filter(func(choice): return str(choice.id) != missed)
	return practice


func _correct(id: String) -> void:
	var item := current_step()
	result = "correct"
	result_option = id
	mascot_pose = "giga_celebrate"
	feedback_text = str(item.get("feedback", "✓  Bagus! Kamu berhasil."))
	var p := store.profile()
	var lesson := _active_lesson()
	var key := "%s/%d" % [lesson.id, step_index]
	p.done[key] = true
	p.last_title = lesson.title
	var stats: Dictionary = p.stats.get(lesson.id, {"activities": 0, "mistakes": 0})
	stats.activities = int(stats.activities) + 1
	stats.mistakes = int(stats.mistakes) + attempt_mistakes
	p.stats[lesson.id] = stats
	if category_index >= 0:
		var category: Dictionary = categories[category_index]
		p.category_steps[category.id] = step_index + 1 if step_index + 1 < lesson.steps.size() else 0
		if step_index + 1 == lesson.steps.size():
			p.completed[lesson.id] = true
	else:
		p.step = step_index + 1
		if step_index + 1 == lesson.steps.size():
			p.completed[lesson.id] = true
			p.stickers[lesson.id] = STICKERS[world_index]
			if lesson_index + 1 < lessons.size() and _unlocked(lesson_index + 1):
				p.lesson = lessons[lesson_index + 1].id
			else:
				p.lesson = ""
			p.step = 0
	if not is_demo:
		store.save()
	render()
	_pose("giga_celebrate", true)
	audio.effect("correct")
	var cues: Array = []
	if item.kind == "train":
		cues.append_array(item.get("part_voices", []))
	cues.append(item.get("target_voice", ""))
	cues.append(item.get("feedback_voice", common.get("correct", "")))
	audio.speak(cues, Callable(), Callable(), item.kind == "listen")


func _after_correct() -> void:
	if result != "correct":
		return
	if step_index + 1 == _active_lesson().steps.size():
		session_count += 1
		open_screen("reward")
		audio.effect("finish")
		get_tree().create_timer(0.56).timeout.connect(func():
			if screen == "reward" and category_index < 0:
				audio.effect("sticker")
		)
		audio.speak([catalog_data.get("finished", "") if category_index >= 0 else common.get("finish", "")])
		return
	if current_step().kind in ["read", "story"]:
		audio.effect("page")
	step_index += 1
	prepare_step()
	open_screen("activity")
	_narrate_prompt()


func _leave_activity() -> void:
	if category_index >= 0:
		_open_catalog(false)
	else:
		open_screen("map")


func _reward(rest: bool) -> void:
	section_header("Saatnya istirahat" if rest else "Pelajaran selesai!", _leave_activity)
	var width := ui_size.x
	var height := ui_size.y
	var panel_x := width * 0.45 if not portrait else width * 0.13
	var panel_w := width * 0.5 if not portrait else width * 0.74
	var panel_y := (height - 432) / 2.0 + 29 if not portrait else height * 0.47
	var card := Rect2(panel_x, panel_y, panel_w, 432)
	var mascot_area := Rect2(25, height * 0.2, width * 0.45, height * 0.73)
	if portrait:
		mascot_area = Rect2(width * 0.19, height * 0.055, width * 0.62, height * 0.38)
	mascot = image(stage, "giga_listen" if rest else "giga_celebrate", mascot_area)
	panel(stage, card, PAPER, 37, Color("#ffffff"), 3)
	var art_id: String = "giga" if rest or category_index >= 0 else STICKERS[world_index]
	image(stage, art_id, Rect2(panel_x + panel_w / 2.0 - 69, panel_y + 17, 138, 132))
	var heading := "Rehat sebentar, yuk." if rest else ("Latihan selesai!" if category_index >= 0 else "Stiker baru!")
	words(stage, heading, Rect2(panel_x + 18, panel_y + 146, panel_w - 36, 57), 47, INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	var sub := "Minum air atau regangkan badan." if rest else "%s selesai." % _active_lesson().title
	words(stage, sub, Rect2(panel_x + 22, panel_y + 210, panel_w - 44, 50), 25, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	var primary := "Lanjutkan" if rest else "Pelajaran berikutnya"
	var callback := _continue_from_break if rest else _next_lesson
	if category_index >= 0:
		primary = "Kembali ke Pilih Belajar"
		callback = _leave_activity
	elif lesson_index + 1 >= lessons.size():
		primary = "Kembali ke kampung"
	action(stage, primary, Rect2(panel_x + 37, panel_y + 274, panel_w - 74, 62), callback, DEEP_GREEN, 28, WHITE)
	if category_index >= 0:
		return
	var second := "Lanjut nanti" if rest else "Buka Buku Stiker"
	action(stage, second, Rect2(panel_x + 37, panel_y + 349, panel_w - 74, 56), func(): open_screen("home" if rest else "collection"), GOLD, 25)


func _next_lesson() -> void:
	var next := lesson_index + 1
	if not _unlocked(next):
		open_screen("map")
		return
	if session_count >= int(store.settings.session):
		open_screen("break")
		audio.speak([common.get("break", "")])
		return
	var count := session_count
	start_lesson(next, true)
	session_count = count


func _continue_from_break() -> void:
	if _unlocked(lesson_index + 1):
		start_lesson(lesson_index + 1, true)
	else:
		open_screen("map")


func _collection() -> void:
	section_header("Buku Stiker", func(): open_screen("map"))
	var area := Rect2(35, 107, ui_size.x - 70, ui_size.y - 142)
	panel(stage, area, Color("#fff9ebf5"), 30)
	var stickers: Dictionary = store.profile().stickers
	if stickers.is_empty():
		image(stage, "buku", Rect2(ui_size.x / 2.0 - 130, area.position.y + 48, 260, minf(260, area.size.y * 0.48)))
		words(stage, "Selesaikan pelajaran untuk mendapat stiker.", Rect2(area.position.x + 30, area.get_center().y + 64, area.size.x - 60, 60), 31, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)
		return
	var list := list_scroll(stage, area.grow(-23))
	row_label(list, "%d stiker dikumpulkan" % stickers.size(), 29, true)
	var grid := GridContainer.new()
	grid.columns = 3 if portrait else 6
	grid.add_theme_constant_override("h_separation", 13)
	grid.add_theme_constant_override("v_separation", 13)
	list.add_child(grid)
	for lesson in lessons:
		if not stickers.has(lesson.id):
			continue
		var tile := Control.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(133, 135)
		grid.add_child(tile)
		panel(tile, Rect2(0, 0, 132, 130), GREEN, 25)
		image(tile, str(stickers[lesson.id]), Rect2(16, 5, 100, 93))
		words(tile, str(lesson.title), Rect2(5, 93, 122, 33), 16, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)


func _song() -> void:
	section_header("Ayo Baca Bersama", func(): open_screen("map"))
	var width := ui_size.x
	var height := ui_size.y
	var rectangle := Rect2(width * 0.42, (height - 422) / 2.0 + 35, width * 0.54, 422)
	var mascot_area := Rect2(38, height * 0.2, width * 0.39, height * 0.69)
	if portrait:
		rectangle = Rect2(62, height * 0.43, width - 124, 490)
		mascot_area = Rect2(width * 0.2, height * 0.08, width * 0.60, height * 0.32)
	image(stage, "giga_greet", mascot_area)
	panel(stage, rectangle, PAPER, 38)
	var x := rectangle.position.x + 26
	var y := rectangle.position.y
	var w := rectangle.size.x - 52
	words(stage, "Bernyanyi bersama Giga", Rect2(x, y + 25, w, 62), 40, DEEP_GREEN, true, HORIZONTAL_ALIGNMENT_CENTER)
	lyric_label = words(stage, song_lyric if song_active else "Ba, bi, bu", Rect2(x, y + 97, w, 122), 54, INK, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	words(stage, "Dengarkan, lalu tirukan saat musik memberi jeda.", Rect2(x, y + 230, w, 64), 24, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	action(stage, "■   Berhenti" if song_active else "▶   Putar lagu", Rect2(x, y + 321, w, 70), _toggle_song, DEEP_GREEN, 29, WHITE)


func _toggle_song() -> void:
	if song_active:
		_stop_song()
		render()
		return
	song_active = true
	song_lyric = "Siap bernyanyi?"
	audio.set_music("singalong")
	audio.song_revision += 1
	var revision := audio.song_revision
	for verse in curriculum.get("song", []):
		get_tree().create_timer(float(verse.get("start", 1.2))).timeout.connect(_sing.bind(revision, verse))
	get_tree().create_timer(49.0).timeout.connect(func():
		if revision == audio.song_revision and screen == "song":
			_stop_song()
			render()
	)
	render()


func _sing(revision: int, verse: Dictionary) -> void:
	if revision != audio.song_revision or not song_active:
		return
	song_lyric = str(verse.text)
	if is_instance_valid(lyric_label):
		lyric_label.text = song_lyric
	audio.speak([verse.voice])


func _stop_song() -> void:
	audio.stop_all()
	song_active = false
	song_lyric = ""


func _enter_gate() -> void:
	gate_number = randi_range(3, 7)
	gate_error = false
	open_screen("gate")


func _gate() -> void:
	section_header("Area Orang Tua", func(): open_screen("home"))
	var width := minf(ui_size.x - 75, 720)
	var x := (ui_size.x - width) * 0.5
	var y := (ui_size.y - 330) * 0.52
	panel(stage, Rect2(x, y, width, 333), PAPER, 34)
	words(stage, "Untuk orang tua", Rect2(x + 25, y + 27, width - 50, 48), 38, INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	words(stage, "Berapa %d × 3?" % gate_number, Rect2(x + 25, y + 92, width - 50, 52), 39, INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	var answers := [gate_number * 3, gate_number * 3 + 3, gate_number * 3 - 2]
	answers.shuffle()
	for i in range(answers.size()):
		var button_w := (width - 83) / 3.0
		action(stage, str(answers[i]), Rect2(x + 25 + i * (button_w + 16), y + 173, button_w, 70),
			_gate_answer.bind(answers[i]), [GREEN, BLUE, GOLD][i], 32)
	if gate_error:
		words(stage, "Coba hitung sekali lagi.", Rect2(x + 18, y + 258, width - 36, 49), 24, INK, false, HORIZONTAL_ALIGNMENT_CENTER)


func _gate_answer(value: int) -> void:
	if value == gate_number * 3:
		open_screen("parents")
	else:
		gate_error = true
		render()


func _parent_layout(title: String, back: Callable) -> VBoxContainer:
	section_header(title, back)
	var width := minf(ui_size.x - 65, 1030)
	var area := Rect2((ui_size.x - width) * 0.5, 106, width, ui_size.y - 135)
	panel(stage, area, Color("#fffaf0f7"), 31)
	return list_scroll(stage, area.grow(-22))


func _parents() -> void:
	var list := _parent_layout("Orang Tua", func(): open_screen("home"))
	var profile := store.profile()
	row_label(list, "Profil belajar", 33, true)
	row_action(list, "%s  ›" % _profile_name(store.active), func(): open_screen("profiles"), GREEN)
	var saved := _lookup(str(profile.lesson))
	var last := str(profile.get("last_title", "Belum ada aktivitas selesai"))
	row_label(list, "Pelajaran terakhir: %s" % last)
	if saved >= 0:
		row_label(list, "Posisi tersimpan: %s" % lessons[saved].title)
	row_label(list, "Aktivitas selesai: %d • Pelajaran selesai: %d" % [profile.done.size(), profile.completed.size()])
	var reviews: Array[String] = []
	for item in profile.mistakes.values():
		if item is Dictionary and int(item.get("count", 0)) >= 2 and not str(item.target) in reviews:
			reviews.append(str(item.target))
	if not reviews.is_empty():
		row_label(list, "Bisa diulang bersama: " + ", ".join(reviews.slice(0, 5)), 25)
	row_action(list, "Pilih titik awal belajar  ›", func(): open_screen("jump"), GOLD)
	row_label(list, "Suara dan gerakan", 33, true)
	var captions := {"voice": "Narasi", "music": "Musik", "effects": "Efek suara", "motion": "Animasi"}
	for key in captions:
		var caption: String = captions[key]
		var value: bool = store.settings[key]
		row_action(list, "%s: %s" % [caption, "Aktif  ✓" if value else "Mati  ○"], _set_setting.bind(key, not value))
	var amount: int = store.settings.session
	row_action(list, "Pengingat istirahat setelah %d pelajaran  ↻" % amount, _set_setting.bind("session", amount % 6 + 1))
	row_label(list, "Informasi", 33, true)
	row_action(list, "Privasi dan kredit  ›", func(): open_screen("privacy"))
	row_action(list, "Hapus progres profil ini  ›", func(): open_screen("erase"), Color("#f5cec8"))


func _set_setting(key: String, value: Variant) -> void:
	store.settings[key] = value
	if key == "voice" and not value:
		audio.stop_voice()
	if key == "music" and not value:
		audio.set_music("")
	if key == "effects" and not value:
		audio.sounds.stop()
	if not is_demo:
		store.save()
	render()


func _profile_name(index: int) -> String:
	var name_text: String = store.profiles[index].name
	return name_text if not name_text.is_empty() else "Profil %d" % (index + 1)


func _profiles() -> void:
	var list := _parent_layout("Profil lokal", func(): open_screen("parents"))
	for i in range(store.profiles.size()):
		var prefix := "✓  " if i == store.active else ""
		var avatar: String = ["Giga", "Bola", "Padi"][int(store.profiles[i].avatar)]
		row_action(list, prefix + _profile_name(i) + "  ·  " + avatar, _select_profile.bind(i), GREEN if i == store.active else PAPER)
	if store.profiles.size() < 3:
		row_action(list, "+  Tambah profil", _add_profile, GOLD)
	row_label(list, "Nama panggilan opsional", 27, true)
	var edit := LineEdit.new()
	edit.text = str(store.profile().name)
	edit.placeholder_text = "Isi nama jika diinginkan"
	edit.max_length = 20
	edit.custom_minimum_size = Vector2(0, 66)
	edit.add_theme_stylebox_override("normal", box_style(WHITE, 17, INK, 2))
	edit.add_theme_color_override("font_color", INK)
	list.add_child(edit)
	row_action(list, "Simpan nama", _save_name.bind(edit), BLUE)
	row_action(list, "Ganti avatar  ↻", _next_avatar, GREEN)


func _select_profile(index: int) -> void:
	store.active = index
	session_count = 0
	if not is_demo:
		store.save()
	render()


func _add_profile() -> void:
	if store.profiles.size() < 3:
		store.profiles.append(store.new_profile(store.profiles.size()))
		_select_profile(store.profiles.size() - 1)


func _save_name(edit: LineEdit) -> void:
	store.profile().name = edit.text.strip_edges()
	if not is_demo:
		store.save()
	render()


func _next_avatar() -> void:
	var profile := store.profile()
	profile.avatar = (int(profile.avatar) + 1) % Progress.AVATARS.size()
	if not is_demo:
		store.save()
	render()


func _jump() -> void:
	var list := _parent_layout("Pilih titik awal", func(): open_screen("parents"))
	row_label(list, "Pilih dunia lalu pelajaran. Kemajuan sebelumnya tersimpan.", 24)
	for i in range(worlds.size()):
		row_action(list, str(worlds[i].title) + "  ›", _jump_lessons.bind(i), WORLD_COLORS[i])


func _jump_lessons(index: int) -> void:
	jump_world = index
	open_screen("jump_lessons")


func _parent_start(index: int) -> void:
	store.profile().override = maxi(int(store.profile().override), index)
	start_lesson(index, false)


func _erase() -> void:
	var list := _parent_layout("Konfirmasi hapus progres", func(): open_screen("parents"))
	row_label(list, "Hapus progres %s?" % _profile_name(store.active), 35, true)
	row_label(list, "Riwayat pelajaran, aktivitas, favorit, dan stiker profil ini akan dihapus dari perangkat.", 25)
	row_action(list, "Simpan progres", func(): open_screen("parents"), GREEN)
	row_action(list, "Ya, hapus progres profil ini", _clear_progress, Color("#f5cec8"))


func _clear_progress() -> void:
	store.reset_profile()
	session_count = 0
	open_screen("parents")


func _privacy() -> void:
	var list := _parent_layout("Privasi dan kredit", func(): open_screen("parents"))
	row_label(list, "PT Deploy Dulu Pulang Nanti", 31, true)
	row_label(list, "Abacagah menyimpan nama panggilan opsional, avatar, pengaturan, hasil aktivitas, favorit, dan stiker secara lokal di perangkat. Game berjalan tanpa akun, iklan, analitik, kamera, mikrofon, atau pengiriman data lewat jaringan.")
	row_label(list, "Data belajar tersimpan sampai progres dihapus melalui Area Orang Tua atau data aplikasi dihapus lewat pengaturan Android. Menghapus data aplikasi juga menghapus profil dan pengaturan lokal.")
	row_label(list, "Dukungan privasi: seandyadryan2@gmail.com")
	row_label(list, "Ilustrasi dan musik: karya orisinal untuk Abacagah. Suara Giga dihasilkan oleh AI dalam bahasa Indonesia (Supertonic 3). Font: Atkinson Hyperlegible Next, SIL Open Font License 1.1.")
