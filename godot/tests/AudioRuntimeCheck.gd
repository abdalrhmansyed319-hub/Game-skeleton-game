extends Node
## Real Godot runtime checks for recorded dialogue. Run from a windowed/X11
## display with a real audio driver; headless DisplayServer intentionally skips
## recorded playback in Sfx.gd and is not a valid audio test.
## The test backs up and restores user settings and save files.

const Catalogue := preload("res://scripts/autoload/VoiceCatalogue.gd")
const Endings := preload("res://scripts/levels/Endings.gd")
const Scenes := preload("res://scripts/levels/Scenes.gd")

const FILES := [
	"user://settings.cfg", "user://save_auto.json", "user://save_previous.json",
	"user://save_1.json", "user://save_2.json", "user://save_3.json",
]

var main
var checks := 0
var failures := 0
var _backup := {}
var _clip_failures: Array = []
var _loaded_clips := 0
var _required_clips := 0
var _optional_clips := 0
var _sections := {}
var _active_section := ""
var _section_start_checks := 0
var _section_start_failures := 0
var _report_path := ""
var _original_values := {}
var _capture_path := ""
var _voice_capture_start := 0
var _voice_capture_end := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func seconds(value: float) -> void:
	await get_tree().create_timer(value, true, false, true).timeout

func _close_section() -> void:
	if _active_section == "":
		return
	_sections[_active_section] = {
		"checks": checks - _section_start_checks,
		"failures": failures - _section_start_failures,
	}
	_active_section = ""

func section(name: String) -> void:
	_close_section()
	_active_section = name
	_section_start_checks = checks
	_section_start_failures = failures
	print("== ", name)

func voice_debug() -> String:
	var length := 0.0
	var position := 0.0
	if Sfx._voice.stream != null:
		length = Sfx._voice.stream.get_length()
		position = Sfx._voice.get_playback_position()
	return "playing=%s stream_paused=%s tree_paused=%s modal=%s cine=%s/%s pos=%.3f len=%.3f queue=%d" % [
		Sfx._voice.playing, Sfx._voice.stream_paused, get_tree().paused,
		UI.modal_open(), UI.cine.visible, UI.cine.paused, position, length, Sfx._voice_queue.size(),
	]

func active_voice_players() -> Array:
	var result: Array = []
	for p in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if p.bus == &"Voice" and p.playing:
			result.append(p)
	return result

func silence_background() -> void:
	Sfx.stop_dialogue()
	Sfx.ambient(false)
	Sfx.mood("")
	for p in Sfx._pool:
		p.stop()

func capture_size() -> int:
	if _capture_path == "" or not FileAccess.file_exists(_capture_path):
		return 0
	var f := FileAccess.open(_capture_path, FileAccess.READ)
	if f == null:
		return 0
	var length := f.get_length()
	f.close()
	return length

func stream_for_clip(clip_id: String) -> AudioStream:
	var folder := "voice_optional" if clip_id in Catalogue.OPTIONAL_CLIPS else "voice"
	return load("res://assets/audio/" + folder + "/" + clip_id + ".ogg") as AudioStream

func first_stream(text: String, allow_optional := false) -> AudioStream:
	var ids := Sfx.resolve_voice_ids(text, allow_optional)
	if ids.is_empty():
		return null
	return stream_for_clip(ids[0])

func wait_for_stream_change(old_stream: AudioStream, timeout: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if Sfx._voice.stream != old_stream:
			return true
		await get_tree().process_frame
	return Sfx._voice.stream != old_stream

func row_control(root: Node, label_text: String, control_type: String):
	# Settings rows are direct HBox children. Do not match an ancestor row whose
	# recursive descendants happen to contain the same label.
	for row in root.find_children("*", "HBoxContainer", true, false):
		var matches := false
		for child in row.get_children():
			if child is Label and child.text == label_text:
				matches = true
		if not matches:
			continue
		for child in row.get_children():
			if child.is_class(control_type):
				return child
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for p in FILES:
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_bytes(p)
			DirAccess.remove_absolute(p)
	_report_path = OS.get_environment("LSB_RUNTIME_REPORT")
	_capture_path = OS.get_environment("LSB_AUDIO_CAPTURE")
	for key in Settings.values:
		_original_values[key] = Settings.values[key]
	main = load("res://scenes/Main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	get_tree().create_timer(120.0, true, false, true).timeout.connect(_on_watchdog)
	_run.call_deferred()

func _on_watchdog() -> void:
	print("WATCHDOG: audio runtime checks exceeded 120 seconds")
	await Sfx.quit_game(2)

func _run() -> void:
	await frames(10)
	# Keep the test independent of a developer's saved audio preferences.
	for key in ["volume", "sfx", "ambience", "voice"]:
		Settings.values[key] = 1.0
	Settings.values["dialogue_voice"] = true
	Settings.values["tts"] = false
	Settings.changed.emit()
	print("Godot ", Engine.get_version_info().get("string", "unknown"))
	print("DisplayServer=", DisplayServer.get_name(), " output=", AudioServer.get_output_device(), " mix_rate=", AudioServer.get_mix_rate())
	check(DisplayServer.get_name() != "headless", "audio test requires a non-headless DisplayServer")
	check(Sfx.bank.size() == Sfx.NAMES.size(), "existing SFX bank remains complete")

	await test_clip_imports()
	await test_bus_and_playback()
	await test_ui_dialogue()
	await test_combined_sequence()
	await test_dynamic_and_optional()
	await test_pause_and_menus()
	await test_cinematics_and_scenes()
	await finish()

func test_clip_imports() -> void:
	section("Godot import recognition")
	var manifest: Dictionary = {}
	var parsed_manifest = JSON.parse_string(FileAccess.get_file_as_string("res://docs/audio/audio_manifest.json"))
	if parsed_manifest is Dictionary:
		manifest = parsed_manifest
	check(parsed_manifest is Dictionary, "audio manifest parses")
	if not parsed_manifest is Dictionary:
		return
	var entries: Array = []
	entries.append_array(manifest.get("voice_clips", []))
	entries.append_array(manifest.get("optional_journal_narration", []))
	_required_clips = manifest.get("voice_clips", []).size()
	_optional_clips = manifest.get("optional_journal_narration", []).size()
	check(_required_clips == 386, "386 required clips are listed")
	check(_optional_clips == 9, "9 optional clips are listed")
	var seen := {}
	for entry in entries:
		var clip_id := str(entry.get("id", ""))
		var path := str(entry.get("file", ""))
		check(not seen.has(clip_id), "unique clip id: " + clip_id)
		seen[clip_id] = true
		var stream := load(path) as AudioStreamOggVorbis
		if stream == null or stream.get_length() <= 0.0:
			_clip_failures.append({"id": clip_id, "path": path, "error": "Godot could not load a non-empty OGG stream"})
			check(false, "Godot loads " + clip_id)
		else:
			_loaded_clips += 1
	check(_clip_failures.is_empty(), "all 395 OGGs are recognized by Godot")
	print("Godot loaded ", _loaded_clips, "/", entries.size(), " recorded OGGs")

func test_bus_and_playback() -> void:
	section("Voice bus, volume, mute and replacement")
	UI.close_all()
	get_tree().paused = false
	var voice_index := AudioServer.get_bus_index(&"Voice")
	check(voice_index >= 0, "Voice bus exists")
	if voice_index < 0:
		return
	check(Sfx._voice.bus == &"Voice", "recorded dialogue routes to Voice bus")
	var old_values := {}
	for key in ["volume", "sfx", "ambience", "voice", "dialogue_voice", "tts"]:
		old_values[key] = Settings.values[key]
	Settings.values["dialogue_voice"] = true
	Settings.values["tts"] = false
	Settings.changed.emit()
	for key in ["volume", "sfx", "ambience", "voice"]:
		Settings.values[key] = 1.0
	Settings.changed.emit()
	for bus in ["Master", "SFX", "Ambience", "Voice"]:
		var index := AudioServer.get_bus_index(bus)
		check(index >= 0, "bus exists: " + bus)
		if index >= 0:
			check(not AudioServer.is_bus_mute(index), "bus is audible at full volume: " + bus)
	Settings.values["voice"] = 0.0
	Settings.changed.emit()
	check(AudioServer.is_bus_mute(voice_index), "zero voice volume mutes Voice bus")
	Settings.values["voice"] = 0.5
	Settings.changed.emit()
	check(not AudioServer.is_bus_mute(voice_index), "nonzero voice volume unmutes Voice bus")
	check(is_equal_approx(AudioServer.get_bus_volume_db(voice_index), linear_to_db(0.5)), "Voice bus volume follows setting")

	var entry := {}
	var manifest: Dictionary = {}
	var parsed_manifest = JSON.parse_string(FileAccess.get_file_as_string("res://docs/audio/audio_manifest.json"))
	if parsed_manifest is Dictionary:
		manifest = parsed_manifest
	for candidate in manifest.get("voice_clips", []):
		if candidate.get("id", "") == "prologue_build_01":
			entry = candidate
			break
	if entry.is_empty() and not manifest.get("voice_clips", []).is_empty():
		entry = manifest["voice_clips"][0]
	check(not entry.is_empty(), "representative recorded line exists")
	if entry.is_empty():
		return
	var text := str(entry.get("text", ""))
	var speaker := str(entry.get("speaker", ""))
	var clip_id := str(entry.get("id", ""))
	var expected := stream_for_clip(clip_id)
	silence_background()
	# Isolate the representative Voice segment from SFX and ambience in the
	# PulseAudio monitor capture. The original settings are restored below.
	Settings.values["sfx"] = 0.0
	Settings.values["ambience"] = 0.0
	Settings.changed.emit()
	_voice_capture_start = capture_size()
	var started := Sfx.play_dialogue(text, speaker)
	check(started, "recorded dialogue starts through Sfx.play_dialogue")
	check(Sfx._voice.playing, "recorded AudioStreamPlayer is playing")
	check(Sfx._voice.stream == expected, "correct recording is assigned")
	check(active_voice_players().size() == 1, "exactly one Voice player is active")
	await seconds(0.2)
	_voice_capture_end = capture_size()
	check(Sfx._voice.playing, "recorded playback remains active after audio frames: " + voice_debug())

	var second := {}
	for candidate in manifest.get("voice_clips", []):
		if str(candidate.get("id", "")) != clip_id and not str(candidate.get("text", "")).is_empty():
			second = candidate
			if stream_for_clip(str(candidate.get("id", ""))) != expected:
				break
	if not second.is_empty():
		var old_stream: AudioStream = Sfx._voice.stream
		var second_started := Sfx.play_dialogue(str(second.get("text", "")), str(second.get("speaker", "")))
		check(second_started, "a second recorded line starts")
		check(Sfx._voice.stream != old_stream, "old recording is replaced, not overlapped")
		check(active_voice_players().size() == 1, "replacement leaves one active Voice player")
	Sfx.stop_dialogue()
	check(not Sfx._voice.playing, "stop_dialogue stops recorded playback")
	check(Sfx._voice_queue.is_empty() and is_zero_approx(Sfx._voice_duration), "stop_dialogue clears sequence state")
	check(active_voice_players().is_empty(), "no Voice player remains active after stop")
	for key in old_values:
		Settings.values[key] = old_values[key]
	Settings.changed.emit()

func test_ui_dialogue() -> void:
	section("UI dialogue transitions")
	UI.close_all()
	if UI.cine.visible:
		UI.cine.finish()
	if UI.director.active:
		UI.director.finish()
	UI.clear_dialogue()
	silence_background()
	var lines := [
		["Narrator", "Rain falls over Brindlewick. Festival banners hang across the streets."],
		["Radio", "\"Leave yesterday behind at the Night of Clear Waters!\""],
	]
	UI.say(lines)
	await frames(4)
	check(not UI._current.is_empty(), "UI starts the first queued line")
	check(UI._sub_panel.visible, "UI subtitle is visible")
	check(Sfx._voice.playing, "UI line starts recorded audio")
	var first_text := str(UI._current[1])
	var first_stream := first_stream(first_text)
	check(Sfx._voice.stream == first_stream, "UI resolves the first cinematic line")
	check(UI._line_time >= Sfx.voice_duration(first_text) + 0.2, "subtitle timing includes recorded duration")
	UI._advance()
	await frames(3)
	check(not UI._current.is_empty(), "UI advances to the next line")
	check(Sfx._voice.playing, "next UI line starts recorded audio")
	check(active_voice_players().size() == 1, "UI transition does not overlap voices")
	UI.clear_dialogue()
	await frames(2)
	check(UI._queue.is_empty() and UI._current.is_empty(), "clear_dialogue empties UI queue")
	check(not Sfx._voice.playing, "clear_dialogue stops old dialogue")
	check(not UI._sub_panel.visible, "clear_dialogue hides subtitle")

func test_combined_sequence() -> void:
	section("Combined recorded sequence")
	UI.close_all()
	get_tree().paused = false
	UI.clear_dialogue()
	silence_background()
	var text := "A child laughs. Someone calls: 'Elly.'"
	var ids := Sfx.resolve_voice_ids(text)
	check(ids == ["ch1_red_shoe_01", "ch1_red_shoe_02"], "combined source resolves both clips")
	if ids.size() != 2:
		return
	var first := stream_for_clip(ids[0])
	var second := stream_for_clip(ids[1])
	var started := Sfx.play_dialogue(text, "Narrator")
	check(started, "combined sequence starts through recorded playback")
	check(Sfx._voice.stream == first, "combined sequence starts with first clip")
	check(Sfx._voice_queue.size() == 1, "combined sequence queues exactly one remaining clip")
	check(is_equal_approx(Sfx._voice_duration, first.get_length() + second.get_length()), "combined duration includes both clips")
	var changed := await wait_for_stream_change(first, first.get_length() + 3.0)
	check(changed, "combined sequence advances on the real finished signal")
	check(Sfx._voice.stream == second, "combined sequence plays second clip next")
	check(Sfx._voice_queue.is_empty(), "combined sequence has no stale queued clip")
	check(active_voice_players().size() <= 1, "combined transition has no overlapping Voice player")
	await seconds(second.get_length() + 1.0)
	check(not Sfx._voice.playing, "combined sequence stops after its final clip")
	check(is_zero_approx(Sfx._voice_duration), "combined sequence clears duration after final clip")
	Sfx.stop_dialogue()

func test_dynamic_and_optional() -> void:
	section("Dynamic and optional recorded lines")
	var cases := [
		["Primed turbines: 0 of 3.", "ch2_turbine_count_01"],
		["Primed turbines: 1 of 3.", "ch2_turbine_count_02"],
		["Primed turbines: 2 of 3.", "ch2_turbine_count_03"],
		["Three slots. I've got 0 of the tags.", "ch5_tag_count_01"],
		["Three slots. I've got 1 of the tags.", "ch5_tag_count_02"],
		["Three slots. I've got 2 of the tags.", "ch5_tag_count_03"],
		["Not yet. The interlock on that route is still shut - deal with lantern district pressure first. I've marked it.", "system_interlock_01"],
		["Not yet. The interlock on that route is still shut - deal with the float works first. I've marked it.", "system_interlock_02"],
		["Not yet. The interlock on that route is still shut - deal with relay store first. I've marked it.", "system_interlock_03"],
		["Not yet. The interlock on that route is still shut - deal with the lamp ward first. I've marked it.", "system_interlock_04"],
		["Not yet. The interlock on that route is still shut - deal with the echo archive first. I've marked it.", "system_interlock_05"],
	]
	for case in cases:
		UI.clear_dialogue()
		UI.say([["Morrow", case[0]]])
		await frames(3)
		var ids := Sfx.resolve_voice_ids(case[0])
		check(ids == [case[1]], "dynamic line resolves: " + case[1])
		check(Sfx._voice.stream == stream_for_clip(case[1]), "dynamic line plays expected recording: " + case[1])
		check(active_voice_players().size() <= 1, "dynamic line has no duplicate voice")
	UI.clear_dialogue()
	var optional_text := "A child laughing. Then someone calling, again and again: 'Elly? Elly.'"
	check(Sfx.resolve_voice_ids(optional_text).is_empty(), "optional journal narration is opt-in")
	check(not Sfx.play_dialogue(optional_text), "optional narration does not play automatically")
	check(Sfx.play_dialogue(optional_text, "Narrator", true), "optional narration plays when explicitly enabled")
	check(Sfx._voice.stream == stream_for_clip("journal_01"), "optional journal_01 recording is selected")
	Sfx.stop_dialogue()

func test_pause_and_menus() -> void:
	section("Pause, resume, menus and settings")
	UI.close_all()
	get_tree().paused = false
	UI.clear_dialogue()
	silence_background()
	var text := "Rain falls over Brindlewick. Festival banners hang against the streets."
	# Use an actually mapped line rather than relying on a similarly worded string.
	text = "Rain falls over Brindlewick. Festival banners hang over the streets."
	if Sfx.resolve_voice_ids(text).is_empty():
		text = "Rain falls over Brindlewick. Festival banners hang across the streets."
	Sfx.play_dialogue(text)
	await seconds(0.25)
	check(Sfx._voice.playing, "voice plays before pause menu")
	UI.menus.pause_menu()
	await frames(3)
	check(get_tree().paused, "pause menu pauses the game tree")
	await seconds(0.15)
	check(Sfx._voice.stream_paused, "pause menu pauses recorded stream")
	var paused_position := Sfx._voice.get_playback_position()
	await seconds(0.25)
	check(is_equal_approx(paused_position, Sfx._voice.get_playback_position()), "playback position stays fixed while paused")
	UI.close_modal()
	await frames(3)
	check(not get_tree().paused, "resume unpauses game tree")
	check(not Sfx._voice.stream_paused, "resume unpauses recorded stream")

	UI.menus.settings_menu()
	await frames(3)
	var settings_page = UI.screens.get_child(UI.screens.get_child_count() - 1)
	settings_page.show_page("Audio")
	await frames(2)
	var voice_slider = row_control(settings_page, "Dialogue voices", "HSlider")
	check(voice_slider != null, "Audio settings contains Dialogue voices slider")
	if voice_slider != null:
		voice_slider.value = 0.0
		await frames(2)
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")), "Audio settings slider mutes Voice bus")
		voice_slider.value = 0.7
		await frames(2)
		check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")), "Audio settings slider restores Voice bus")
	settings_page.show_page("Subtitles")
	await frames(2)
	var voice_toggle = row_control(settings_page, "Recorded dialogue voices", "CheckButton")
	check(voice_toggle != null, "Subtitles settings contains recorded dialogue toggle")
	if voice_toggle != null:
		Sfx.play_dialogue(text)
		await frames(2)
		voice_toggle.set_pressed_no_signal(false)
		voice_toggle.toggled.emit(false)
		await frames(2)
		check(not Settings.get_v("dialogue_voice"), "recorded dialogue toggle changes setting")
		check(not Sfx._voice.playing, "turning recorded dialogue off stops current voice")
		voice_toggle.set_pressed_no_signal(true)
		voice_toggle.toggled.emit(true)
	UI.close_all()
	get_tree().paused = false
	Sfx.stop_dialogue()

func test_cinematics_and_scenes() -> void:
	section("Cinematics, director and scene changes")
	UI.close_all()
	get_tree().paused = false
	UI.clear_dialogue()
	silence_background()
	# Start a line, then prove that starting a story card stops it.
	Sfx.play_dialogue("Rain falls over Brindlewick. Festival banners hang across the streets.")
	await frames(2)
	var cards := Endings.opening()
	UI.cine.play(cards)
	# play()/next() start their streams synchronously. Check before software
	# rendering frames can take longer than a short recording.
	check(UI.cine.visible and get_tree().paused, "story cards enter cinematic pause state")
	check(Sfx._voice.playing, "story card starts recorded narration: " + voice_debug())
	check(not Sfx._voice.stream_paused, "unpaused story card narration plays")
	var card_count := 0
	while UI.cine.visible and card_count < cards.size():
		var card: Dictionary = cards[UI.cine.index]
		var ids := Sfx.resolve_voice_ids(str(card.get("text", "")), false)
		check(not ids.is_empty(), "opening card has a recorded mapping: " + str(card.get("text", "")))
		if not ids.is_empty():
			check(Sfx._voice.stream == stream_for_clip(ids[0]), "opening card plays mapped recording")
			check(active_voice_players().size() == 1, "opening card has one active voice: " + voice_debug())
		UI.cine.next()
		card_count += 1
	await frames(3)
	check(not UI.cine.visible and not get_tree().paused, "finishing story cards restores game tree")
	check(not Sfx._voice.playing, "finishing story cards stops dialogue")

	# Exercise an actual in-engine director scene, including its shot transitions.
	main.start_chapter("ch1")
	await frames(5)
	check(main.level != null and main.level.id == "ch1", "game loads chapter 1")
	UI.close_all()
	if UI.cine.visible:
		UI.cine.finish()
	if UI.director.active:
		UI.director.finish()
	UI.clear_dialogue()
	var intro := Scenes.intro(main.level)
	check(not intro.is_empty(), "chapter 1 has an in-engine intro scene")
	if not intro.is_empty():
		UI.director.play(main.level, intro)
		await frames(3)
		check(UI.director.active, "director scene becomes active")
		var shot_count := 0
		var mapped_shots := 0
		while UI.director.active and shot_count < intro.size() + 1:
			var shot: Dictionary = intro[UI.director.index]
			var ids := Sfx.resolve_voice_ids(str(shot.get("text", "")))
			if not ids.is_empty():
				mapped_shots += 1
				check(Sfx._voice.stream == stream_for_clip(ids[0]), "director shot plays mapped recording")
				check(active_voice_players().size() <= 1, "director shot has no duplicate voice")
			UI.director._next()
			await frames(2)
			shot_count += 1
		check(mapped_shots > 0, "director scene exercised recorded dialogue")
		check(not UI.director.active, "director scene finishes")
		check(not Sfx._voice.playing, "director finish stops dialogue")

	# A real level change must silence the previous scene's voice.
	main.start_chapter("ch1")
	await frames(4)
	Sfx.play_dialogue("Lantern Junction. Every drain in the old quarter ends up here.")
	await frames(2)
	main.start_chapter("ch2")
	await frames(5)
	check(main.level != null and main.level.id == "ch2", "game changes to chapter 2")
	check(not Sfx._voice.playing or active_voice_players().size() <= 1, "scene change leaves at most one active voice")
	UI.close_all()
	if UI.cine.visible:
		UI.cine.finish()
	if UI.director.active:
		UI.director.finish()
	UI.clear_dialogue()
	check(not Sfx._voice.playing, "scene change cleanup stops dialogue")

func finish() -> void:
	UI.close_all()
	if UI.cine.visible:
		UI.cine.finish()
	if UI.director.active:
		UI.director.finish()
	UI.clear_dialogue()
	get_tree().paused = false
	silence_background()
	_close_section()
	var report := {
		"engine_version": Engine.get_version_info().get("string", "unknown"),
		"display_server": DisplayServer.get_name(),
		"audio_output_device": str(AudioServer.get_output_device()),
		"audio_mix_rate": AudioServer.get_mix_rate(),
		"voice_capture_start_bytes": _voice_capture_start,
		"voice_capture_end_bytes": _voice_capture_end,
		"checks": checks,
		"failures": failures,
		"required_clips": _required_clips,
		"optional_clips": _optional_clips,
		"loaded_clips": _loaded_clips,
		"clip_failures": _clip_failures,
		"sections": _sections,
		"executed": "Godot import/load, Sfx playback state, UI dialogue, real combined-sequence finished signal, dynamic/optional lines, pause/resume, settings, cinematics, director, scene changes, and PulseAudio monitor capture",
		"not_proven": "No human listening test; measured PCM confirms non-silent output for the representative segment, not subjective quality or audibility of every clip.",
	}
	if _report_path != "":
		var f := FileAccess.open(_report_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(report, "\t") + "\n")
			f.close()
			print("Runtime report: ", _report_path)
	for key in _original_values:
		Settings.values[key] = _original_values[key]
	Settings.changed.emit()
	for p in FILES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
		if _backup.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_buffer(_backup[p])
				f.close()
	print("Audio runtime checks: ", checks, " checks, ", failures, " failures")
	await Sfx.quit_game(1 if failures else 0)
