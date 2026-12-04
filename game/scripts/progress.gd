extends RefCounted

const AVATARS := ["giga", "bola", "padi"]
const DEFAULT_SETTINGS := {
	"voice": true, "music": true, "effects": true, "motion": true, "session": 3
}

var profiles: Array = []
var active: int = 0
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var path := "user://kemajuan.json"


func profile() -> Dictionary:
	return profiles[active]


func new_profile(avatar: int) -> Dictionary:
	return {
		"name": "", "avatar": avatar, "lesson": "", "step": 0, "override": 0,
		"favorites": {}, "category_steps": {}, "catalog_scroll": 0.0,
		"last_title": "Belum ada aktivitas selesai", "completed": {}, "stickers": {}, "mistakes": {}, "stats": {}, "done": {},
	}


func load_data() -> void:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if not data is Dictionary or not data.get("profiles") is Array:
			continue
		for entry in data.profiles:
			if not entry is Dictionary or profiles.size() == AVATARS.size():
				continue
			var restored := new_profile(profiles.size())
			for key in restored:
				var fallback = restored[key]
				var value = entry.get(key, fallback)
				if typeof(value) == typeof(fallback) or (fallback is int and value is float):
					restored[key] = value
			restored.avatar = clampi(int(restored.avatar), 0, AVATARS.size() - 1)
			profiles.append(restored)
		if profiles.is_empty():
			continue
		active = clampi(int(data.get("active", 0)), 0, profiles.size() - 1)
		if data.get("settings") is Dictionary:
			for key in settings:
				var value = data.settings.get(key, settings[key])
				if settings[key] is bool and value is bool:
					settings[key] = value
				elif key == "session" and (value is int or value is float):
					settings[key] = clampi(int(value), 1, 6)
		return
	profiles = [new_profile(0)]


func save() -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Kemajuan gagal disimpan: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"schema": 1, "profiles": profiles, "active": active, "settings": settings}))
	file.flush()
	file.close()
	var absolute := ProjectSettings.globalize_path(path)
	var backup := absolute + ".bak"
	if FileAccess.file_exists(absolute):
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(absolute, backup) != OK:
			push_warning("Cadangan kemajuan gagal dibuat.")
			return
	if DirAccess.rename_absolute(absolute + ".tmp", absolute) != OK:
		push_warning("Kemajuan baru gagal dipasang.")


func reset_profile() -> void:
	var previous := profile()
	var clean := new_profile(int(previous.avatar))
	clean.name = previous.name
	profiles[active] = clean
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(absolute + suffix):
			DirAccess.remove_absolute(absolute + suffix)
	# Replace both snapshots with the reset data so recovery cannot restore it.
	save()
	save()
