extends SceneTree

func _initialize() -> void:
	var icon := Image.new()
	var error := icon.load_svg_from_string(FileAccess.get_file_as_string("res://assets/art/app_icon_source.svg"))
	if error != OK:
		push_error("Icon SVG cannot be decoded.")
		quit(error)
		return
	icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var mascot := Image.new()
		var mascot_error := mascot.load_svg_from_string(FileAccess.get_file_as_string("res://assets/art/giga_greet.svg"))
		if mascot_error != OK:
			quit(mascot_error)
			return
		quit(mascot.save_png(args[0]))
		return
	quit(icon.save_png("res://assets/art/app_icon.png"))
