extends Node
## Sound effects, environmental ambience, mood layers and recorded dialogue.
## SFX files live directly in assets/audio; recorded dialogue lives in voice/ and
## voice_optional/ and is resolved by VoiceCatalogue.gd.

const DIR := "res://assets/audio/"
const Catalogue := preload("res://scripts/autoload/VoiceCatalogue.gd")
const NAMES := ["step_tile", "step_metal", "step_water", "bones", "clank", "valve", "gate", "steam", "spray", "pickup",
	"ui", "solve", "wrong", "hit", "squeak", "clicks", "drag", "phone", "whisper", "surge", "radio", "knock", "groan",
	"drip_0", "drip_1", "drip_2", "step_tile_1", "step_tile_2", "step_metal_1", "step_metal_2", "step_water_1",
	"step_water_2", "bones_1", "bones_2", "mood_threat", "mood_safe",
	"flood", "splash", "creak", "stamp", "sluice", "bell", "whoosh", "parry", "scuff", "choir_inhale", "choir_shout", "bell_slam", "amb_prologue", "amb_ch1", "amb_ch2", "amb_ch3", "amb_ch4", "amb_ch5", "amb_ch6"]

var bank := {}
var _pool: Array = []
var _mood: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _mood_name := ""
var _district := ""
var _voice_queue: Array = []
var _voice_streams := {}
var _voice_duration := 0.0
var _system_text := ""
var _system_voice := ""
var _dialogue_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The window close button goes through quit_game() too.
	get_tree().auto_accept_quit = false
	for n in NAMES:
		var stream: AudioStreamOggVorbis = load(DIR + n + ".ogg")
		# One bad file must not take the rest of the audio down with it.
		if stream == null:
			push_error("Missing sound: %s%s.ogg (rebuild with tools/audio*.py)" % [DIR, n])
			continue
		stream.loop = n.begins_with("amb_") or n.begins_with("mood_") or n == "flood"
		bank[n] = stream
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	_mood = AudioStreamPlayer.new()
	_mood.bus = &"Ambience"
	add_child(_mood)
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = &"Ambience"
	add_child(_ambient)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"SFX"
	_voice.finished.connect(_on_voice_finished)
	add_child(_voice)
	Settings.changed.connect(_apply_volume)
	_apply_volume()

func _apply_volume() -> void:
	_bus(&"Master", float(Settings.get_v("volume")), 0.0)
	_bus(&"SFX", float(Settings.get_v("sfx")), 0.0)
	_bus(&"Ambience", float(Settings.get_v("ambience")), 0.0)
	_bus(&"Voice", float(Settings.get_v("voice")), 0.0)
	_ambient.volume_db = -4.0
	_mood.volume_db = -2.0
	if not Settings.get_v("dialogue_voice"):
		stop_dialogue()

func _bus(bus: StringName, linear: float, offset: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.001, linear)) + offset)
		AudioServer.set_bus_mute(i, linear <= 0.0)

## Footsteps and bone rattles pick a random take.
func _variant(sound_name: String) -> String:
	if bank.has(sound_name + "_1"):
		var i := randi() % 3
		return sound_name if i == 0 else "%s_%d" % [sound_name, i]
	return sound_name

func play(sound_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	sound_name = _variant(sound_name)
	if not bank.has(sound_name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = bank[sound_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return

## Positional one-shot.
func play_at(parent: Node, pos: Vector3, sound_name: String, volume_db := 0.0, max_dist := 24.0) -> void:
	sound_name = _variant(sound_name)
	if not bank.has(sound_name) or parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.stream = bank[sound_name]
	p.volume_db = volume_db
	p.max_distance = max_dist
	p.unit_size = 5.0
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

## Extra layer over the district ambience: "safe", "threat" or "".
func mood(layer: String) -> void:
	if layer == _mood_name:
		return
	_mood_name = layer
	if not bank.has("mood_" + layer):
		_mood.stop()
		return
	_mood.stream = bank["mood_" + layer]
	_mood.play()

func ambient(on: bool, district := "") -> void:
	if district != "" and bank.has("amb_" + district) and district != _district:
		_district = district
		_ambient.stream = bank["amb_" + district]
		_ambient.stop()
	if on and not _ambient.playing:
		if _ambient.stream == null:
			_ambient.stream = bank.get("amb_prologue")
		_ambient.play()
	elif not on:
		_ambient.stop()

# ---------------------------------------------------------------- recorded dialogue
## Normalize whitespace without changing punctuation, quotes, or dynamic values.
func _normalize_text(value: String) -> String:
	var normalized := value.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	return " ".join(normalized.split(" ", false))

## Resolve a displayed line to one or more clip IDs. A combined source line can
## intentionally resolve to a sequence (for example narration followed by Elly).
func resolve_voice_ids(text: String, allow_optional := false) -> Array:
	var key := _normalize_text(text)
	var ids: Array = []
	if Catalogue.TEXT_CLIPS.has(key):
		ids.append(Catalogue.TEXT_CLIPS[key])
	elif Catalogue.SOURCE_CLIPS.has(key):
		for clip_id in Catalogue.SOURCE_CLIPS[key]:
			ids.append(clip_id)
	var resolved: Array = []
	for clip_id in ids:
		if allow_optional or not clip_id in Catalogue.OPTIONAL_CLIPS:
			resolved.append(clip_id)
	return resolved

func _voice_stream(clip_id: String) -> AudioStream:
	var folder := "voice_optional" if clip_id in Catalogue.OPTIONAL_CLIPS else "voice"
	var path := DIR + folder + "/" + clip_id + ".ogg"
	if _voice_streams.has(path):
		return _voice_streams[path] as AudioStream
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	if stream is AudioStreamOggVorbis:
		stream.loop = false
	_voice_streams[path] = stream
	return stream

## Load a complete sequence. A missing clip must not result in a partial line.
func _recorded_streams(text: String, allow_optional: bool) -> Array:
	var streams: Array = []
	for clip_id in resolve_voice_ids(text, allow_optional):
		var stream := _voice_stream(clip_id)
		if stream == null:
			return []
		streams.append(stream)
	return streams

## Duration of the recorded sequence, used to keep subtitles/cinematics up long
## enough. It is zero in headless tests or when recorded dialogue is disabled.
func voice_duration(text: String, _speaker: String = "", allow_optional := false) -> float:
	if DisplayServer.get_name() == "headless" or not Settings.get_v("dialogue_voice") or text == "":
		return 0.0
	var total := 0.0
	for stream in _recorded_streams(text, allow_optional):
		total += stream.get_length()
	return total

## Play recorded dialogue, falling back to the old system TTS only when no
## recording is available. Returns true when a recorded sequence was started.
func play_dialogue(text: String, _speaker: String = "", allow_optional := false) -> bool:
	stop_dialogue()
	if DisplayServer.get_name() == "headless" or text == "":
		return false
	var started := false
	if Settings.get_v("dialogue_voice"):
		var streams := _recorded_streams(text, allow_optional)
		var duration := 0.0
		for stream in streams:
			duration += stream.get_length()
		if not streams.is_empty():
			_voice_queue = streams
			_voice_duration = duration
			_voice.stream = _voice_queue.pop_front()
			_voice.play()
			started = true
	if not started:
		_speak_system(text)
	return started

func _speak_system(text: String) -> void:
	if not Settings.get_v("tts") or DisplayServer.get_name() == "headless" or text == "":
		return
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		return
	_system_text = text
	_system_voice = voices[0]
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, _system_voice, 70)

## DisplayServer's TTS has no pause API. Keep the current fallback line so it can
## be restarted after a modal or cinematic pause; recorded audio uses stream_paused.
func _dialogue_should_pause() -> bool:
	if not get_tree().paused:
		return false
	var ui = get_tree().root.get_node_or_null("UI")
	if ui == null or ui.modal_open():
		return true
	if ui.cine != null and ui.cine.visible:
		return ui.cine.paused
	return true

func _process(_delta: float) -> void:
	if _voice == null:
		return
	var should_pause := _dialogue_should_pause()
	if should_pause == _dialogue_paused:
		return
	_dialogue_paused = should_pause
	_voice.stream_paused = should_pause
	if should_pause:
		if _system_text != "":
			DisplayServer.tts_stop()
	elif _system_text != "":
		_speak_system(_system_text)

## Stop both recorded dialogue and any system-TTS fallback before a line/scene
## changes. This prevents a previous character speaking over the next one.
func stop_dialogue() -> void:
	var had_system_voice := _system_text != ""
	_voice_queue.clear()
	_voice_duration = 0.0
	_system_text = ""
	_system_voice = ""
	_dialogue_paused = false
	if _voice != null:
		_voice.stream_paused = false
		_voice.stop()
	# Linux TTS can report a null synth when no speech engine is installed.
	# Only stop a fallback line that was actually started; recorded playback
	# must not produce unrelated TTS errors on every stop/scene transition.
	if had_system_voice and DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()

func _on_voice_finished() -> void:
	if _voice_queue.is_empty():
		_voice_duration = 0.0
		return
	_voice.stream = _voice_queue.pop_front()
	_voice.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

## Quit cleanly: silence everything and give the audio thread a moment to release its
## playbacks, otherwise Godot reports the streams as leaked on exit. The extra
## process frames let deferred frees (queue_free from level swaps, one-shot
## positional players) actually run before the engine checks for leaks; the
## fixed delay alone raced them on fast machines and intermittently reported
## ObjectDB instances/resources as leaked at exit.
func quit_game(code := 0) -> void:
	stop_dialogue()
	for p in get_tree().root.find_children("*", "", true, false):
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D:
			p.stop()
	await get_tree().process_frame
	await get_tree().create_timer(0.15, true, false, true).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	OS.delay_msec(60)
	get_tree().quit(code)
