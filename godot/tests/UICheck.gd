extends Node
## Interface behaviour: real key and mouse events, destructive-action guards, settings, layout fit.
##   godot --headless --fixed-fps 60 --path . res://tests/UICheck.tscn
## Saves and settings in user:// are backed up and restored.
var main
var checks := 0
var failures := 0
var _backup := {}

const FILES := ["user://settings.cfg", "user://save_auto.json", "user://save_previous.json", "user://save_1.json", "user://save_2.json", "user://save_3.json"]

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

func focus_text() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return f.text if f is Button else ""

func visible_buttons() -> Array:
	return UI.screens.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())

func find(prefix: String) -> Button:
	var all := visible_buttons()
	all.reverse()
	for b in all:
		if b.text.begins_with(prefix):
			return b
	return null

## A real left click through the viewport, at the button's on-screen centre.
func click(prefix: String) -> void:
	var b := find(prefix)
	check(b != null, "button exists: " + prefix)
	if b == null:
		return
	var at: Vector2 = get_viewport().get_final_transform() * b.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	await frames(1)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		Input.parse_input_event(e)
		await frames(2)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for p in FILES:
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_bytes(p)
			DirAccess.remove_absolute(p)
	main = load("res://scenes/Main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	_run.call_deferred()

func _run() -> void:
	await frames(10)
	print("== audio")
	check(Sfx.bank.size() == Sfx.NAMES.size(), "every sound loads (%d/%d)" % [Sfx.bank.size(), Sfx.NAMES.size()])
	for bus in ["SFX", "Ambience", "Voice"]:
		check(AudioServer.get_bus_index(bus) >= 0, "bus exists: " + bus)
	var voice_cases := [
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
	for case in voice_cases:
		check(Sfx.resolve_voice_ids(case[0]) == [case[1]], "recorded voice resolves: " + str(case[1]))
	check(
		Sfx.resolve_voice_ids("A child laughs. Someone calls: 'Elly.'") == ["ch1_red_shoe_01", "ch1_red_shoe_02"],
		"combined source line plays both recorded clips"
	)
	var optional_text := "A child laughing. Then someone calling, again and again: 'Elly? Elly.'"
	check(Sfx.resolve_voice_ids(optional_text).is_empty(), "optional journal narration is not automatic")
	check(Sfx.resolve_voice_ids(optional_text, true) == ["journal_01"], "optional journal narration can be enabled")

	print("== title and keyboard navigation")
	check(UI.modal_open() and find("Continue") == null, "no Continue without a save")
	check(focus_text() == "New Shift", "New Shift focused, got '%s'" % focus_text())
	await key(KEY_DOWN)
	check(focus_text() == "Load", "down arrow moves to Load, got '%s'" % focus_text())
	await key(KEY_UP)
	await key(KEY_ENTER)
	check(find("Standard") != null, "Enter opens shift selection")
	await key(KEY_ESCAPE)
	check(find("New Shift") != null and find("Standard") == null, "Escape returns to title")
	await key(KEY_ESCAPE)
	check(UI.modal_open(), "Escape cannot close the title itself")

	print("== corrupt save")
	var f := FileAccess.open("user://save_auto.json", FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	main.to_title()
	await frames(3)
	check(not Game.has_save("auto") and find("Continue") == null, "a corrupt save does not offer Continue")

	print("== overwrite protection (mouse)")
	Game.new_game(1)
	Game.level_id = "ch3"
	Game.save_to("auto")
	main.to_title()
	await frames(20)
	check(find("Continue") != null, "Continue offered for a valid save")
	await click("New Shift")
	await click("Night Shift")
	check(find("Start new shift") != null, "new game asks before replacing")
	check(focus_text() == "Cancel", "safe choice is focused")
	await click("Cancel")
	check(Game.read_save("auto").get("level_id") == "ch3", "cancel keeps the save")
	await click("Night Shift")
	await click("Start new shift")
	await frames(5)
	check(Game.level_id == "prologue" and Game.difficulty == 2, "confirmed new game starts")
	check(Game.read_save("previous").get("level_id") == "ch3", "replaced checkpoint is kept as Previous shift")
	UI.cine.finish()
	await frames(5)
	UI.director.finish()
	UI.clear_dialogue()
	await frames(5)

	print("== pause, resume, settings from pause")
	await key(KEY_ESCAPE)
	check(get_tree().paused and find("Resume") != null, "Escape pauses")
	await click("Settings")
	check(find("Done") != null, "settings open over pause")
	await key(KEY_ESCAPE)
	check(find("Resume") != null and get_tree().paused, "Escape returns to pause")
	await click("Return to main menu")
	check(find("Leave shift") != null, "leaving asks first")
	await click("Cancel")
	check(main.playing(), "cancel stays in game")
	await click("Resume")
	check(not get_tree().paused and not UI.modal_open(), "Resume unpauses")

	print("== journal")
	await key(KEY_J)
	for s in ["Survey Map", "Personnel", "Recovered", "Echo Log", "Field Manual", "Equipment", "Work Order"]:
		await click(s)
		check(UI.modal_open(), "journal section " + s)
	await click("Recovered")
	var search: LineEdit = UI.screens.find_children("*", "LineEdit", true, false)[0]
	search.grab_focus()
	await frames(2)
	await key(KEY_J)
	check(UI.modal_open(), "typing J in the search box does not close the journal")
	find("Work Order").grab_focus()
	await key(KEY_J)
	check(not UI.modal_open(), "journal key closes")

	print("== station overwrite")
	Game.save_to("1")
	UI.menus.station_menu()
	await frames(3)
	await click("Save to slot 1")
	check(find("Overwrite") != null, "occupied slot asks before overwriting")
	await click("Cancel")
	await click("Save to slot 2")
	check(Game.has_save("2") and find("Back to work") != null, "empty slot saves directly")
	await click("Back to work")
	check(not UI.modal_open(), "station closes")

	print("== save / load round trip")
	Game.parts = 11
	Game.save_to("3")
	Game.parts = 0
	main.load_slot("3")
	await frames(5)
	check(Game.parts == 11, "load restores state")

	print("== settings apply and persist")
	UI.director.finish()
	UI.menus.settings_menu()
	await frames(3)
	for p in ["Display", "Graphics", "Audio", "Controls", "Subtitles", "Accessibility", "Gameplay"]:
		await click(p)
		check(visible_buttons().size() > 7, "settings page " + p)
	var root := get_tree().root
	var was := Settings.values.duplicate()
	Settings.apply_preset(1)    # Low (index 0 is now Very Low)
	check(root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale, 0.75), "Low preset reaches the viewport")
	check(not main.level.env.volumetric_fog_enabled and not main.level.env.ssao_enabled, "Low preset reaches the environment")
	Settings.apply_preset(3)    # High, the original look
	check(root.msaa_3d == Viewport.MSAA_2X and main.level.env.ssr_enabled == Perf.forward_plus(), "High preset applies")
	Settings.set_v("sfx", 0.5)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) - linear_to_db(0.5)) < 0.1, "effects volume drives its bus")
	Settings.set_v("voice", 0.5)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")) - linear_to_db(0.5)) < 0.1, "dialogue volume drives its bus")
	Settings.set_v("ambience", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")), "ambience can be muted")
	Settings.set_v("ui_scale", 1.2)
	check(is_equal_approx(root.content_scale_factor, 1.2), "UI scale applies")
	var saved := Settings.values.duplicate()
	Settings.values["sfx"] = 1.0
	Settings.load_settings()
	check(is_equal_approx(Settings.values["sfx"], saved["sfx"]) and is_equal_approx(Settings.values["ui_scale"], 1.2), "settings persist")
	await frames(3)
	await click("Controls")
	var page: Control = UI.screens.get_child(UI.screens.get_child_count() - 1)
	check(page.page == "Controls", "mouse click lands at UI scale 1.2 (page is %s)" % page.page)
	page.show_page("Controls")
	await frames(2)
	var found := visible_buttons().filter(func(b): return b.text == "E")
	check(not found.is_empty(), "interact binding listed")
	var bind: Button = found[0]
	bind.pressed.emit()
	await frames(2)
	await key(KEY_G)
	check(Settings.key_label("interact") == "G", "rebinding through the screen")
	Settings.reset_bindings()
	for k in was:
		Settings.set_v(k, was[k])
	UI.close_all()

	print("== layout fit")
	check(Settings.RESOLUTIONS.has("3440 × 1440") and Settings.RESOLUTIONS.has("2560 × 1080") and Settings.RESOLUTIONS.has("1920 × 1200"), "window sizes cover ultrawide and 16:10")
	check(Game.BRIEFS.size() == Game.LEVEL_NAMES.size(), "every district has a journal brief")
	var cases: Array = []
	for res in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(1024, 768)]:
		for s in [1.0, 1.25]:
			cases.append([res, s])
	for res in [Vector2i(800, 600), Vector2i(1024, 576), Vector2i(1280, 1024), Vector2i(2560, 1440), Vector2i(3440, 1440)]:
		cases.append([res, 1.0])
	cases.append([Vector2i(800, 600), 1.25])
	for entry in cases:
		var res: Vector2i = entry[0]
		var scale: float = entry[1]
		root.size = res
		Settings.set_v("ui_scale", scale)
		main.to_title()
		await frames(4)
		fits("title", res, scale)
		var title: Control = UI.screens.get_child(UI.screens.get_child_count() - 1)
		var prev_bottom := -1.0
		var stacked := true
		for c in title._col.get_children():
			if c is Control and c.size.y > 0.0:
				var rr: Rect2 = c.get_global_rect()
				if rr.position.y < prev_bottom - 4.0:
					stacked = false
				prev_bottom = maxf(prev_bottom, rr.end.y)
		check(stacked, "title column stacks without overlap %s x%.2f" % [res, scale])
		for open in [UI.menus.settings_menu, UI.menus.chapter_menu, UI.menus.new_game_menu, UI.menus.load_menu, UI.menus.credits_menu]:
			open.call()
			await frames(4)
			fits(str(open.get_method()), res, scale)
			var shade: Control = UI.screens.get_child(UI.screens.get_child_count() - 1)
			if shade.get_child_count() > 0 and shade.get_child(0) is PanelContainer:
				check(get_viewport().get_visible_rect().grow(2.0).encloses(shade.get_child(0).get_global_rect()), "panel fits %s %s x%.2f" % [str(open.get_method()), res, scale])
			UI.close_modal()
		main.start_chapter("ch2")
		UI.director.finish()
		UI.clear_dialogue()
		await frames(4)
		for open in [UI.menus.pause_menu, UI.menus.journal, UI.menus.station_menu, UI.menus.workbench_menu]:
			UI.close_all()
			open.call()
			await frames(4)
			fits(str(open.get_method()), res, scale)
		UI.close_all()
		var vp := get_viewport().get_visible_rect()
		UI.objective("Follow the red ledger line")
		UI.prompt("[E]  Read the work order")
		UI.hud.tuner_bands = ["steady", "pulsing", "silent"]
		UI.hud.tuner_note = "test tone"
		await frames(3)
		var og: Rect2 = UI._objective.get_global_rect()
		check(vp.grow(2.0).encloses(Rect2(og.position, UI._objective.plate_size())), "objective fits %s x%.2f" % [res, scale])
		check(vp.grow(2.0).encloses(UI._prompt.get_global_rect()), "prompt fits %s x%.2f" % [res, scale])
		check(vp.grow(2.0).encloses(UI.hud.tuner_rect()), "tuner fits %s x%.2f" % [res, scale])
		var pl = main.level.player
		check(pl != null, "player exists %s" % res)
		if pl != null:
			var want: float = pl._fit_fov(68.0)
			if vp.size.x / vp.size.y < 16.0 / 9.0:
				check(want > 68.5, "narrow %s widens fov to %.1f" % [res, want])
			else:
				check(is_equal_approx(want, 68.0), "wide %s keeps fov %.1f" % [res, want])
		UI.hud.tuner_bands = []
		UI.prompt("")
		UI.say([["Dot", "A long line of dialogue that has to wrap across more than one row so the panel is tested properly, Morrow."]])
		await frames(6)
		var r: Rect2 = UI._sub_panel.get_global_rect()
		check(r.size.x > minf(600.0, vp.size.x * 0.8) and r.size.y < 260 and vp.encloses(r), "subtitle fits %s x%.2f %s" % [res, scale, r])
		UI.caption("a door creaks shut")
		await frames(3)
		check(r.encloses(UI._sub_label.get_global_rect().grow(2.0)), "subtitle text inside panel %s x%.2f" % [res, scale])
		check(not r.intersects(UI._caption.get_global_rect()), "caption clear of subtitles %s x%.2f" % [res, scale])
	Settings.set_v("ui_scale", 1.0)
	print("== arabic translation (opt-in)")
	check(not Loc.enabled and not bool(Settings.get_v("arabic")), "arabic layer off by default")
	check(Loc.translate("Static.") == "Static.", "english passthrough while arabic off")
	check(Loc.speaker_name("Dot") == "Dot", "speaker names english while off")
	var voice_before: Array = Sfx.resolve_voice_ids("Static.")
	Loc.set_enabled(true)
	await frames(2)
	check(Loc.enabled and bool(Settings.get_v("arabic")), "arabic layer on after toggle")
	var cfg := ConfigFile.new()
	check(cfg.load("user://settings.cfg") == OK and bool(cfg.get_value("options", "arabic", false)), "arabic choice persists in settings.cfg")
	check(Loc.translate("Static.") == "تشويش.", "dialogue line translates")
	check(Loc.speaker_name("Dot") == "دوت", "speaker name translates")
	check(Loc.translate("Pick up empty cans") == "التقط علب فارغة", "interact label translates")
	check(Loc.translate("Open door B") == "افتح الباب B", "dynamic label prefix translates")
	check(Sfx.resolve_voice_ids("Static.") == voice_before, "voice lookup still keyed to the english line")
	UI.objective("Restart Pump 3.")
	check(UI._objective._shown() == "أعد تشغيل المضخة 3.", "objective tag shows arabic")
	UI.prompt("[E]  Pick up empty cans")
	# No frame wait: the player's own prompt scan rewrites the bar every frame.
	check(UI._prompt._label == "التقط علب فارغة", "prompt label shows arabic")
	root.size = Vector2i(800, 600)
	Settings.set_v("ui_scale", 1.25)
	main.to_title()
	await frames(4)
	fits("title-arabic", Vector2i(800, 600), 1.25)
	UI.menus.settings_menu.call()
	await frames(4)
	click("الترجمة")
	await frames(4)
	fits("settings-arabic", Vector2i(800, 600), 1.25)
	UI.close_modal()
	main.start_chapter("ch2")
	UI.director.finish()
	UI.clear_dialogue()
	await frames(4)
	UI.say([["Dot", "Night shift, this is dispatch. Morrow - are all your pieces present?"]])
	await frames(6)
	var sub_r: Rect2 = UI._sub_panel.get_global_rect()
	check(sub_r.size.y < 260 and get_viewport().get_visible_rect().grow(2.0).encloses(sub_r), "arabic subtitle fits small window %s" % sub_r)
	check(sub_r.encloses(UI._sub_label.get_global_rect().grow(2.0)), "arabic subtitle text inside panel")
	UI.clear_dialogue()
	Loc.set_enabled(false)
	await frames(2)
	check(not Loc.enabled and Loc.translate("Static.") == "Static.", "english restored after toggle off")
	Settings.set_v("ui_scale", 1.0)
	root.size = Vector2i(1600, 900)
	# Story-card dioramas render at the window aspect, not a stretched 16:9 frame.
	UI.cine.play([{"art": "city", "speaker": "Dot", "text": "Aspect check.", "time": 30.0}])
	await frames(6)
	var stage_view: SubViewport = UI.cine.stage.view
	var vp2 := get_viewport().get_visible_rect().size
	var d1: float = float(stage_view.size.x) / float(stage_view.size.y)
	var d2: float = vp2.x / vp2.y
	check(stage_view.size.x >= 320 and absf(d1 - d2) / d2 < 0.02, "diorama keeps aspect %s vs %s" % [stage_view.size, vp2])
	UI.cine.finish()
	await frames(2)
	# Studio intro: enters tree, skips on input, then frees itself.
	print("== studio intro")
	var splash = ProjectSettings.get_setting("application/boot_splash/image", "<unset>")
	check(str(splash) == "res://boot_splash.png", "boot splash is the studio poster, got %s" % splash)
	var intro = load("res://addons/jamami_intro/jamami_intro.tscn").instantiate()
	add_child(intro)
	await frames(3)
	check(is_instance_valid(intro) and intro.is_inside_tree(), "intro enters tree")
	intro.set("_t", 6.9)
	# Drive the timeline manually so the check does not depend on engine timing.
	var guard := 0
	while is_instance_valid(intro) and intro.is_inside_tree() and guard < 60:
		intro._process(0.05)
		await frames(1)
		guard += 1
	var end_t = intro.get("_t") if is_instance_valid(intro) else -1.0
	check(not is_instance_valid(intro) or not intro.is_inside_tree(), "intro frees itself at the end (t=%s)" % end_t)
	# Failsafe: Main frees a stalled intro instead of leaving the screen black.
	var stalled = load("res://addons/jamami_intro/jamami_intro.tscn").instantiate()
	main.add_child(stalled)
	main.set("_intro", stalled)
	main.set("_intro_start_ms", Time.get_ticks_msec() - 20000)
	main._process(0.016)
	await frames(2)
	check(not is_instance_valid(stalled), "main frees a stalled intro")
	main.set("_intro", null)
	finish()

## Every visible control outside a scroll area must be on screen.
func fits(screen: String, res: Vector2i, scale: float) -> void:
	var view := get_viewport().get_visible_rect().grow(2.0)
	var bad: Array = []
	for n in UI.screens.find_children("*", "Control", true, false):
		if not (n is Button or n is Label) or not n.is_visible_in_tree():
			continue
		var p: Node = n.get_parent()
		while p and not p is ScrollContainer:
			p = p.get_parent()
		if p == null and not view.encloses(n.get_global_rect()):
			bad.append(n.text.left(24))
	check(bad.is_empty(), "%s fits %dx%d at %.2f: off-screen %s" % [screen, res.x, res.y, scale, bad.slice(0, 4)])

func finish() -> void:
	for p in FILES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
		if _backup.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(_backup[p])
	print("\n%d checks, %d failures" % [checks, failures])
	Sfx.quit_game(1 if failures else 0)
