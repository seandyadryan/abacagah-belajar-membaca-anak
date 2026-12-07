extends SceneTree

const Main := preload("res://main.tscn")
const Progress := preload("res://scripts/progress.gd")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)


func check_voice(game, id: String, context: String) -> void:
	var stream: AudioStream = game.audio.clip(id)
	check(stream is AudioStreamOggVorbis and stream.get_length() > 0.12,
		"%s: klip Ogg %s kosong atau tidak bisa dimuat" % [context, id])


func _validate_steps(game, chapter_id: String, step: Dictionary) -> void:
	for property in ["voice", "target_voice", "hint_voice", "feedback_voice", "stimulus"]:
		if step.has(property):
			check_voice(game, step[property], chapter_id)
	if not str(step.get("art", "")).is_empty():
		check(game.texture(step.art) != null, "%s: gambar %s hilang" % [chapter_id, step.art])
	var choices: Dictionary = {}
	for choice in step.options:
		check(not choices.has(choice.id), "%s: pilihan duplikat %s" % [chapter_id, choice.id])
		choices[choice.id] = choice.label
		if choice.has("voice"):
			check_voice(game, choice.voice, chapter_id)
		if choice.has("art"):
			check(game.texture(choice.art) != null, "%s: gambar %s hilang" % [chapter_id, choice.art])
	if not choices.is_empty():
		check(choices.has(step.answer), "%s: jawaban tidak ada dalam pilihan" % chapter_id)
	for part in step.get("parts", []):
		check(part in choices.values(), "%s: gerbong %s hilang" % [chapter_id, part])
	for cue in step.get("sequence", []):
		check_voice(game, cue, chapter_id)
	if step.kind == "guided":
		check(step.sequence.size() == step.highlights.size(), "Sorotan dan klip panduan berbeda jumlahnya")
		for highlight in step.highlights:
			check(highlight >= 0 and highlight < step.segments.size(), "Indeks sorotan panduan salah")
	for cue in step.get("part_voices", []):
		check_voice(game, cue, chapter_id)
	for line in step.get("lines", []):
		check_voice(game, line.voice, chapter_id)
		for term in line.words:
			check_voice(game, term.voice, chapter_id)
	if step.has("retry"):
		_validate_steps(game, chapter_id, step.retry)


func _run() -> void:
	await _test_intro()
	var game = Main.instantiate()
	game.store.path = "user://abacagah-qa-%s.json" % Time.get_ticks_usec()
	game.skip_intro = true
	root.add_child(game)
	await process_frame
	game.audio.stop_all()
	check(game.worlds.size() == 5 and game.lessons.size() == 30, "Jumlah dunia/pelajaran tidak lengkap")
	check(game.audio.voices.size() >= 100, "Narasi belum lengkap")
	check(game.texture("app_icon") != null, "Ikon aplikasi hilang")
	for id in game.audio.voices:
		check_voice(game, id, "manifest")
	for cue in ["jingle", "kampung", "singalong", "tap", "connect", "page", "sticker", "correct", "finish"]:
		check(game.audio.sound_stream(cue) != null, "Suara %s hilang" % cue)
	var previous := ""
	var visited := {}
	var count := 0
	for world in game.worlds:
		check(world.lessons.size() == 6, "Dunia harus punya enam pelajaran")
		check(game.texture(world.art) != null, "Latar %s hilang" % world.art)
		for lesson in world.lessons:
			check(not visited.has(lesson.id), "ID pelajaran berulang %s" % lesson.id)
			check(lesson.prerequisite == previous, "Prasyarat tak berurutan di %s" % lesson.id)
			check(lesson.steps.size() >= 4 and lesson.steps.size() <= 6, "Jumlah kegiatan di %s salah" % lesson.id)
			previous = lesson.id
			visited[lesson.id] = true
			for item in lesson.steps:
				_validate_steps(game, lesson.id, item)
				count += 1

	check(not game._unlocked(1), "Pelajaran kedua terbuka sebelum belajar")
	var capture := AudioEffectCapture.new()
	var capture_index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture)
	game._start_home()
	check(game.screen == "activity" and game.step_index == 0, "Satu ketukan Mulai gagal")
	check(game.audio.narrator.playing, "Sapaan tidak diputar")
	await create_timer(0.35).timeout
	check(game.audio.narrator.get_playback_position() > 0.05, "Dekode narasi lokal tidak maju")
	var peak := 0.0
	var frames := capture.get_frames_available()
	if frames > 0:
		for frame in capture.get_buffer(frames):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	AudioServer.remove_bus_effect(0, capture_index)
	check(peak > 0.005, "Narasi lokal tidak menghasilkan sinyal pada mixer Godot")
	var first_step: Dictionary = game.current_step()
	var wrong: String = str(first_step.options[1].id)
	game._choose(wrong)
	check(game.result == "retry" and game.tries == 1, "Umpan balik salah tidak aktif")
	game._replay()
	game._replay()
	check(game.audio.narrator.playing and game.audio.queue.size() <= 2, "Antrean narasi menumpuk")
	game._set_setting("voice", false)
	game._set_setting("motion", false)
	check(not game.audio.narrator.playing, "Narasi tidak bisa dihentikan")
	game._choose(str(first_step.answer))
	game._choose(str(first_step.answer))
	check(game.store.profile().stats[game.lessons[0].id].activities == 1, "Jawaban ganda dihitung dua kali")
	check(not game.mascot_tween or not game.mascot_tween.is_running(), "Mode minim gerak masih menganimasi")
	var restored := Progress.new()
	restored.path = game.store.path
	restored.load_data()
	check(restored.profile().step == 1, "Posisi belajar tidak tersimpan setelah aktivitas")
	check(not restored.settings.motion and not restored.settings.voice, "Pengaturan suara/gerakan tidak tersimpan")
	game._after_correct()
	while game.screen == "activity":
		game._choose(str(game.current_step().answer))
		game._after_correct()
	check(game.screen == "reward" and game.store.profile().stickers.size() == 1 and game._unlocked(1), "Stiker dan buka pelajaran gagal")
	game._add_profile()
	check(game.store.profiles.size() == 2 and game.store.profile().stickers.is_empty(), "Profil baru mengambil stiker profil sebelumnya")
	game._add_profile()
	game._add_profile()
	check(game.store.profiles.size() == 3, "Batas tiga profil gagal")
	game._select_profile(0)
	check(game.store.profile().stickers.size() == 1, "Stiker profil pertama hilang")
	game.open_screen("gate")
	game._gate_answer(game.gate_number * 3 - 2)
	check(game.screen == "gate", "Gerbang orang tua menerima jawaban salah")
	game._gate_answer(game.gate_number * 3)
	check(game.screen == "parents", "Gerbang orang tua gagal dibuka")
	game._parent_start(6)
	var market_step: Dictionary = game.current_step()
	var market_miss := str(market_step.options[1].id)
	game._choose(market_miss)
	game._choose(market_miss)
	check(not game.alternate.is_empty() and not game.block_input, "Contoh ulang sesudah dua jawaban keliru gagal")
	game._choose(str(game.current_step().answer))
	check(game.result == "correct", "Latihan Pasar Suku Kata gagal")
	game._parent_start(12)
	var train_step: Dictionary = game.current_step()
	for part in train_step.parts:
		for option in game.options:
			if option.label == part:
				game._place_part(option)
				break
	check(game.result == "correct", "Gerbong tidak bisa dirakit dengan ketukan")
	for exercise_index in [2, 4]:
		game.step_index = exercise_index
		game.prepare_step()
		game.open_screen("activity")
		game._choose(str(game.current_step().answer))
		check(game.result == "correct", "Latihan melengkapi kata atau memilih gambar gagal")
	game._parent_start(18)
	game._set_setting("voice", true)
	game._read_aloud()
	check(game.word_nodes.size() > 0 and game.audio.narrator.playing, "Sorotan kalimat dan suara gagal")
	game._tap_word(0, game.current_step().lines[0].words[0].voice)
	check(game.audio.queue.size() == 1, "Ketukan kata tidak menghentikan bacaan lama")
	game._parent_start(24)
	game._confirm_read()
	game._after_correct()
	game._choose(str(game.current_step().answer))
	check(game.result == "correct", "Pertanyaan bergambar gagal")
	game._clear_progress()
	var cleaned := Progress.new()
	cleaned.path = game.store.path
	cleaned.load_data()
	check(cleaned.profile().stickers.is_empty() and cleaned.profiles.size() == 3, "Hapus progres mengubah profil lain")
	await _test_catalog(game)
	game.audio.stop_all()
	for suffix in ["", ".bak", ".tmp"]:
		var local := ProjectSettings.globalize_path(game.store.path + suffix)
		if FileAccess.file_exists(local):
			DirAccess.remove_absolute(local)
	print("Diperiksa: %d pelajaran, %d aktivitas, %d klip. Kegagalan: %d." %
		[game.lessons.size(), count, game.audio.voices.size(), failures.size()])
	await create_timer(0.65).timeout
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)


func _test_intro() -> void:
	var intro = Main.instantiate()
	intro.store.path = "user://abacagah-intro-qa-%s.json" % Time.get_ticks_usec()
	root.add_child(intro)
	check(intro.screen == "loading" and intro.intro_progress.value < 100, "Pembuka belum tampil sebelum pemuatan")
	for frame in range(12):
		if intro.intro_ready:
			break
		await process_frame
	check(intro.intro_ready and intro.intro_progress.value == 100, "Pembuka tidak menyelesaikan pemuatan")
	check(intro.audio.queue == ["giga_pembuka"] and intro.audio.narrator.playing, "Narasi pembuka Giga tidak diputar")
	var begin: Button
	for child in intro.stage.get_children():
		if child is Button and child.text.contains("Ayo mulai"):
			begin = child
			break
	check(begin != null, "Tombol Ayo mulai pembuka hilang")
	if begin:
		begin.pressed.emit()
	check(intro.screen == "home" and not intro.audio.narrator.playing, "Pembuka tidak berhenti saat masuk beranda")
	intro.queue_free()
	await process_frame


func _mouse_button(down: bool, at: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	return event


func _touch_button(down: bool, at: Vector2) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.position = at
	return event


func _wagon_position(game, label: String) -> Vector2:
	for child in game.stage.get_children():
		if child is Button and child.get_meta("label", "") == label:
			return child.get_global_rect().get_center()
	check(false, "Tombol suku kata hilang: " + label)
	return Vector2.ZERO


func _tap_wagon(game, label: String) -> void:
	var point := _wagon_position(game, label)
	root.push_input(_mouse_button(true, point), true)
	root.push_input(_mouse_button(false, point), true)


func _touch_wagon(game, label: String) -> void:
	var point := _wagon_position(game, label)
	var emulated_press := _mouse_button(true, point)
	emulated_press.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(emulated_press, true)
	root.push_input(_touch_button(true, point), true)
	root.push_input(_touch_button(false, point), true)
	var emulated_release := _mouse_button(false, point)
	emulated_release.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(emulated_release, true)


func _check_train_taps(game) -> void:
	game._start_category(5)
	game.step_index = 1
	game.prepare_step()
	game.open_screen("activity")
	_touch_wagon(game, "bo")
	check(game.phrase_parts == ["bo"], "Ketukan pertama tidak langsung masuk ke slot")
	_tap_wagon(game, "bu")
	check(game.result == "retry" and game.phrase_parts == ["bo"], "Pilihan keliru mengubah suku kata yang benar")
	_tap_wagon(game, "la")
	check(game.result == "correct" and game.phrase_parts == ["bo", "la"], "Dua ketukan tidak merangkai bola")

	game._start_category(6)
	game.step_index = 3
	game.prepare_step()
	game.open_screen("activity")
	var bicycle := false
	for child in game.stage.get_children():
		if child is TextureRect and child.texture and child.texture.resource_path == "res://assets/art/sepeda.svg":
			bicycle = true
	check(bicycle, "Latihan sepeda tidak menampilkan ilustrasi sepeda")
	_tap_wagon(game, "se")
	var wagon := _wagon_position(game, "pe")
	var destination: Vector2 = game.train_destination.get_global_rect().get_center()
	root.push_input(_mouse_button(true, wagon), true)
	var motion := InputEventMouseMotion.new()
	motion.position = destination
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	root.push_input(_mouse_button(false, destination), true)
	check(game.phrase_parts == ["se", "pe"], "Seret ke papan memasang suku kata lebih atau kurang dari sekali")
	_tap_wagon(game, "da")
	check(game.result == "correct" and game.phrase_parts == ["se", "pe", "da"], "Latihan tidak merangkai sepeda")


func _check_picture_vocab(game) -> void:
	for category_index in [8, 9, 10]:
		var category: Dictionary = game.categories[category_index]
		var seen := {}
		for step in category.lesson.steps:
			check(not seen.has(step.target), "%s mengulang nama %s" % [category.title, step.target])
			seen[step.target] = true
			check(step.answer == step.target, "Jawaban pilihan gambar keliru")
			if step.kind == "listen":
				for option in step.options:
					check(not str(option.get("art", "")).is_empty(), "Pilihan gambar tanpa ilustrasi")
			else:
				check(not str(step.get("art", "")).is_empty(), "Soal mencocokkan nama tanpa ilustrasi")
		check(seen.size() == 50, "%s tidak berisi 50 nama berbeda" % category.title)


func _check_centered_next(game) -> void:
	game.store.profile().category_steps["buah"] = 17
	game._start_category(10)
	check(game.step_index == 17, "Pembaruan kosakata tidak memulihkan posisi soal")
	game._choose(str(game.current_step().answer))
	for child in game.stage.get_children():
		if child is Button and child.text.begins_with("Lanjut  ›"):
			var button := child as Button
			var center_x: float = game.ui_size.x * .5 if game.portrait else game.ui_size.x * .645 - 15.5
			check(absf(button.position.x + button.size.x * .5 - center_x) < 2.0
				and button.size.x >= 280.0 and button.size.y >= 60.0
				and button.position.y + button.size.y <= game.ui_size.y - 90,
				"Tombol Lanjut tidak berada di tengah panel atau terlalu dekat tepi")
			var rect := button.get_global_rect()
			var point := rect.get_center()
			var outside := Vector2(rect.end.x + 5, point.y)
			root.push_input(_touch_button(true, outside), true)
			root.push_input(_touch_button(false, point), true)
			check(game.step_index == 17, "Sentuhan yang dimulai di luar dianggap ketuk Lanjut")
			root.push_input(_touch_button(true, point), true)
			root.push_input(_touch_button(false, outside), true)
			check(game.step_index == 17, "Sentuhan yang berakhir di luar dianggap ketuk Lanjut")
			root.push_input(_touch_button(true, point), true)
			var drag := InputEventScreenDrag.new()
			drag.position = outside
			root.push_input(drag, true)
			root.push_input(_touch_button(false, point), true)
			check(game.step_index == 17, "Gerakan keluar lalu kembali dianggap ketuk Lanjut")
			var inside_edge := Vector2(rect.position.x + 8, point.y)
			root.push_input(_touch_button(true, inside_edge), true)
			var emulated_release := _mouse_button(false, inside_edge)
			emulated_release.device = InputEvent.DEVICE_ID_EMULATION
			root.push_input(emulated_release, true)
			root.push_input(_touch_button(false, inside_edge), true)
			check(game.screen == "activity" and game.step_index == 18,
				"Ketukan di bidang tombol Lanjut tidak membuka tepat satu soal")
			return
	check(false, "Tombol Lanjut belum tersedia setelah menjawab")


func _test_catalog(game) -> void:
	var expected := ["huruf", "vokal", "konsonan", "akhir", "suku1", "suku2",
		"suku3", "ngny", "hewan", "sayur", "buah", "warna"]
	check(game.categories.map(func(c): return c.id) == expected, "Urutan 12 kategori keliru")
	_check_picture_vocab(game)
	var number := 0
	for entry in game.categories:
		check_voice(game, entry.voice, entry.id)
		for identifier in entry.art:
			check(game.texture(identifier) != null, "Ilustrasi katalog hilang: " + identifier)
		var scored := 0
		for step in entry.lesson.steps:
			_validate_steps(game, entry.lesson.id, step)
			if entry.id in ["suku2", "suku3"]:
				check(step.get("art") == step.target, "Ilustrasi suku kata tidak mengikuti kata sasaran")
			if step.kind != "guided":
				scored += 1
				check(int(step.question_number) == scored, "Nomor soal tidak berurutan")
			number += 1
		check(scored == 50 and int(entry.lesson.question_count) == scored, "Kategori tidak punya 50 soal: " + str(entry.id))
	game.store.profiles = [game.store.new_profile(0), game.store.new_profile(1)]
	game.store.active = 0
	game.open_screen("home")
	var launch: Button
	for child in game.stage.get_children():
		if child is Button and child.text.contains("Mulai Belajar"):
			launch = child
			break
	check(launch != null, "Mulai Belajar belum tersedia dari homescreen")
	if launch == null:
		return
	launch.pressed.emit()
	check(game.screen == "catalog" and game.catalog_menu.cards.size() == 12, "Mulai Belajar gagal membuka katalog")
	var menu = game.catalog_menu
	check(menu.tally.text.ends_with("0"), "Favorit profil baru bukan nol")
	var heart_at: Vector2 = menu.cards[0].favorite_rect.get_center()
	menu.rail.gui_input.emit(_mouse_button(true, heart_at))
	menu.rail.gui_input.emit(_mouse_button(false, heart_at))
	check(game.screen == "catalog" and game.store.profile().favorites.has("huruf") and menu.tally.text.ends_with("1"),
		"Menekan hati tidak memperbarui favorit secara terpisah")
	var first := Vector2(menu.rail.size.x - 38.0, 210)
	var last := Vector2(34, 205)
	var motion := InputEventMouseMotion.new()
	motion.position = last
	for index in range(2):
		menu.rail.gui_input.emit(_mouse_button(true, first))
		menu.rail.gui_input.emit(motion)
		menu.rail.gui_input.emit(_mouse_button(false, last))
	check(game.screen == "catalog" and is_equal_approx(menu.offset, menu.maximum), "Swipe membuka kartu atau tidak mencapai Warna")
	menu.set_scroll(0)
	var touch_first: Vector2 = menu.rail.global_position + first
	var touch_last: Vector2 = menu.rail.global_position + last
	for index in range(3):
		menu._input(_touch_button(true, touch_first))
		if index == 0:
			var drag := InputEventScreenDrag.new()
			drag.position = touch_last
			menu._input(drag)
		menu._input(_touch_button(false, touch_last))
	check(game.screen == "catalog" and is_equal_approx(menu.offset, menu.maximum),
		"Geser layar sentuh membuka kartu atau tidak mencapai Warna")
	var right: float = 11 * (menu.card_width + menu.GAP) - menu.offset + menu.card_width * .5
	var choice: Vector2 = menu.rail.global_position + Vector2(right, 211)
	menu._input(_touch_button(true, choice))
	menu._input(_touch_button(false, choice))
	check(game.screen == "activity" and game.category_index == 11, "Kartu Warna tidak bisa dibuka")
	check(game.audio.narrator.playing, "Nama kategori atau instruksi Warna tidak mulai")
	game._replay()
	await create_timer(.35).timeout
	check(game.audio.narrator.get_playback_position() > .04, "Tombol Dengar ulang tidak memutar audio lokal")
	game._choose(str(game.current_step().answer))
	game._after_correct()
	game._leave_activity()
	check(game.screen == "catalog" and is_equal_approx(game.catalog_menu.offset, game.catalog_menu.maximum),
		"Posisi setelah pelajaran tidak dipulihkan")
	var restored := Progress.new()
	restored.path = game.store.path
	restored.load_data()
	check(restored.profile().favorites.has("huruf") and int(restored.profile().category_steps.warna) == 1
		and int(restored.profile().catalog_scroll) > 400, "Favorit, progres kategori, atau posisi gagal dipulihkan")
	check(restored.profiles[1].favorites.is_empty(), "Favorit bocor ke profil lain")
	game._start_category(4)
	game.word_nodes[1].pressed.emit()
	check(game.audio.queue == ["v0046"] and game.audio.narrator.stream == game.audio.clip("v0046"),
		"Ketukan bi pada pengenalan memainkan klip lain")
	game.step_index = 2
	game.prepare_step()
	game.open_screen("activity")
	game._choose("bi")
	check(game.result == "retry" and game.audio.queue.front() == "v0046", "Pilihan bi memutar bunyi jawaban lain terlebih dahulu")
	game._start_category(5)
	check(game.current_step().sequence.size() == 3 and game.word_nodes.size() == 3,
		"Bo, la, dan bola belum berupa tiga klip dan tiga sorotan")
	game.audio.stop_voice()
	game._play_guided()
	check(game.audio.cue_gap == .5, "Jeda suku kata berubah")
	var old_revision: int = game.audio.voice_revision
	game._tap_segment(1)
	check(game.audio.voice_revision > old_revision and game.audio.queue.size() == 1,
		"Ketukan cepat tidak membatalkan antrean lama")
	game._set_setting("voice", false)
	_check_train_taps(game)
	_check_centered_next(game)
	for index in range(game.categories.size()):
		game.store.profile().category_steps[game.categories[index].id] = 0
		game._start_category(index)
		check(game.screen == "activity", "Kategori tidak terbuka")
		while game.screen == "activity":
			var active: Dictionary = game.current_step()
			if active.kind == "guided":
				game._confirm_read()
			elif active.kind == "train":
				for part in active.parts:
					for option in game.options:
						if option.label == part:
							game._place_part(option)
							break
			else:
				game._choose(str(active.answer))
			if game.result != "correct":
				check(false, "Kegiatan tidak dapat diselesaikan: " + str(active.prompt))
				break
			game._after_correct()
		check(game.screen == "reward", "Kategori tidak mencapai layar selesai")
		game._leave_activity()
		await process_frame
	print("Katalog: %d kategori dan %d kegiatan diperiksa." % [game.categories.size(), number])
