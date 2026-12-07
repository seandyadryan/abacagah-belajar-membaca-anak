extends Node

var game
var output: String
var narrow := false


func _ready() -> void:
	game = get_parent()
	var args := OS.get_cmdline_user_args()
	var offset := args.find("--capture")
	output = args[offset + 1]
	DirAccess.make_dir_recursive_absolute(output)
	narrow = "--narrow" in args
	_run.call_deferred()


func _save(name: String) -> void:
	await get_tree().create_timer(0.12).timeout
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	var path := output.path_join(name + ".png")
	var error := shot.save_png(path)
	print("%s %s (%s)" % [name, shot.get_size(), error])
	if error != OK:
		get_tree().quit(error)


func _show(index: int, step: int = 0) -> void:
	game.store.profile().override = index
	game.start_lesson(index, false)
	game.step_index = step
	game.prepare_step()
	game.open_screen("activity")


func _run() -> void:
	# Drive the same screens and gameplay handlers as the shipped game.
	game.audio.stop_all()
	game.store.settings.voice = false
	game.store.settings.music = false
	game.store.settings.effects = false
	game.store.settings.motion = false
	if "--vocab-only" in OS.get_cmdline_user_args():
		game._start_category(10)
		game.step_index = 26
		game.prepare_step()
		game.open_screen("activity")
		game._choose(str(game.current_step().answer))
		await _save("Abacagah-lanjut-tengah")
		get_tree().quit()
		return
	if "--train-only" in OS.get_cmdline_user_args():
		game._start_category(6)
		game.step_index = 3
		game.prepare_step()
		game.open_screen("activity")
		for option in game.options:
			if option.label == "se":
				game._place_part(option)
				break
		await _save("Abacagah-rangkai-sepeda")
		get_tree().quit()
		return
	if "--catalog-only" in OS.get_cmdline_user_args():
		game._open_catalog(false)
		await _save("01-pilih-belajar-awal")
		game.catalog_menu.set_scroll(game.catalog_menu.maximum)
		await _save("02-pilih-belajar-akhir")
		get_tree().quit()
		return
	await _save("01-home")
	game.open_screen("map")
	await _save("02-map")
	_show(0)
	await _save("03-listen")
	game._choose(str(game.current_step().answer))
	await _save("03b-listen-correct")
	_show(12)
	await _save("04-train")
	game._place_part(game.options[0])
	await _save("04b-train-first")
	game._place_part(game.options[1])
	await _save("04c-train-correct")
	_show(12, 4)
	await _save("05-match")
	_show(18)
	await _save("06-read")
	game._highlight_word(0)
	await _save("06b-read-word1")
	game._highlight_word(1)
	await _save("06c-read-word2")
	_show(24, 1)
	await _save("07-story")
	_show(0, 3)
	game._choose(str(game.current_step().answer))
	game._after_correct()
	await _save("08-reward")
	game.open_screen("song")
	await _save("09-song")
	game.open_screen("parents")
	await _save("10-parents")
	get_tree().quit()
