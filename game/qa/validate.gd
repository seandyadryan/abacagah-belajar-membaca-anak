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
	check(game.audio.clip(id) != null, "%s: klip %s tidak bisa dimuat" % [context, id])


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
		check_voice(game, choice.voice, chapter_id)
		if choice.has("art"):
			check(game.texture(choice.art) != null, "%s: gambar %s hilang" % [chapter_id, choice.art])
	if not choices.is_empty():
		check(choices.has(step.answer), "%s: jawaban tidak ada dalam pilihan" % chapter_id)
	for part in step.get("parts", []):
		check(part in choices.values(), "%s: gerbong %s hilang" % [chapter_id, part])
	for cue in step.get("part_voices", []):
		check_voice(game, cue, chapter_id)
	for line in step.get("lines", []):
		check_voice(game, line.voice, chapter_id)
		for term in line.words:
			check_voice(game, term.voice, chapter_id)
	if step.has("retry"):
		_validate_steps(game, chapter_id, step.retry)


func _run() -> void:
	var game = Main.instantiate()
	game.store.path = "user://abacagah-qa-%s.json" % Time.get_ticks_usec()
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
	game._start_home()
	check(game.screen == "activity" and game.step_index == 0, "Satu ketukan Mulai gagal")
	check(game.audio.narrator.playing, "Sapaan tidak diputar")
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
				game._select_part(option)
				break
		game._place_part()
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
	game.audio.stop_all()
	for suffix in ["", ".bak", ".tmp"]:
		var local := ProjectSettings.globalize_path(game.store.path + suffix)
		if FileAccess.file_exists(local):
			DirAccess.remove_absolute(local)
	print("Diperiksa: %d pelajaran, %d aktivitas, %d klip. Kegagalan: %d." %
		[game.lessons.size(), count, game.audio.voices.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
