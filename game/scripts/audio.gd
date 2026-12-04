extends Node

var voices: Dictionary = {}
var settings: Dictionary = {}
var narrator: AudioStreamPlayer
var music: AudioStreamPlayer
var sounds: AudioStreamPlayer
var track := ""
var queue: Array = []
var cursor := 0
var cue_callback: Callable
var end_callback: Callable
var song_timers: Array[SceneTreeTimer] = []
var song_revision := 0
var auditioning := false
var cue_gap := 0.0
var voice_revision := 0


func _ready() -> void:
	narrator = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	sounds = AudioStreamPlayer.new()
	add_child(narrator)
	add_child(music)
	add_child(sounds)
	narrator.finished.connect(_finish_cue)
	music.finished.connect(_music_ended)
	narrator.volume_db = -2.0
	sounds.volume_db = -11.0
	music.volume_db = -20.0


func load_manifest() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice_manifest.json"))
	if data is Dictionary:
		var clips = data.get("clips", data)
		if clips is Dictionary:
			for id in clips:
				var item = clips[id]
				voices[id] = item.get("file", "") if item is Dictionary else item
		elif clips is Array:
			for item in clips:
				voices[item.id] = item.file


func clip(id: String) -> AudioStream:
	var filename: String = voices.get(id, "")
	if not filename.is_empty() and not filename.begins_with("res://"):
		filename = "res://" + filename
	if filename.is_empty() or not ResourceLoader.exists(filename):
		return null
	return load(filename) as AudioStream


func sound_stream(id: String) -> AudioStream:
	var filename := "res://assets/sound/%s.ogg" % id
	return load(filename) as AudioStream if ResourceLoader.exists(filename) else null


func set_music(id: String) -> void:
	if not settings.get("music", true):
		id = ""
	if track == id and (music.playing or id.is_empty()):
		return
	music.stop()
	track = id
	music.stream = sound_stream(track) if not track.is_empty() else null
	if music.stream:
		music.play()
	_update_mix()


func _music_ended() -> void:
	if track == "kampung" and music.stream and settings.get("music", true):
		music.play()


func effect(id: String) -> void:
	if not settings.get("effects", true):
		return
	var stream := sound_stream(id)
	if stream:
		sounds.stream = stream
		sounds.play()


func speak(ids: Array, on_cue := Callable(), on_end := Callable(), mute_music := false, gap := 0.0) -> void:
	stop_voice()
	queue = ids.duplicate()
	cursor = 0
	cue_callback = on_cue
	end_callback = on_end
	auditioning = mute_music
	cue_gap = gap
	if not settings.get("voice", true):
		queue.clear()
	_advance()


func _finish_cue() -> void:
	if cue_gap <= 0.0 or cursor >= queue.size():
		_advance()
		return
	if cue_callback.is_valid():
		cue_callback.call(-1)
	var revision := voice_revision
	get_tree().create_timer(cue_gap).timeout.connect(func():
		if revision == voice_revision:
			_advance()
	)


func _advance() -> void:
	while cursor < queue.size():
		var index := cursor
		var stream := clip(str(queue[index]))
		cursor += 1
		if stream == null:
			continue
		if cue_callback.is_valid():
			cue_callback.call(index)
		narrator.stream = stream
		narrator.play()
		_update_mix()
		return
	queue.clear()
	auditioning = false
	_update_mix()
	var callback := end_callback
	end_callback = Callable()
	if callback.is_valid():
		callback.call()


func stop_voice() -> void:
	voice_revision += 1
	narrator.stop()
	queue.clear()
	auditioning = false
	cue_callback = Callable()
	end_callback = Callable()
	_update_mix()


func _update_mix() -> void:
	if auditioning and narrator.playing:
		music.volume_db = -80.0
	elif narrator.playing:
		music.volume_db = -32.0
	else:
		music.volume_db = -19.0


func stop_all() -> void:
	song_revision += 1
	song_timers.clear()
	stop_voice()
	sounds.stop()
	music.stop()
	track = ""
