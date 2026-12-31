extends Node
## Menu flow: title, shift selection, saves, pause, station, journal and puzzle panels.
## Layout lives in scripts/ui/screens/; this file decides what each choice does.
const T := preload("res://scripts/ui/style/Tokens.gd")
const RelayRules := preload("res://scripts/levels/RelayRules.gd")
const TitleScreen := preload("res://scripts/ui/screens/TitleScreen.gd")
const SettingsScreen := preload("res://scripts/ui/screens/SettingsScreen.gd")
const JournalScreen := preload("res://scripts/ui/screens/JournalScreen.gd")

var ui
var _rebinding := ""
var _rebind_button: Button
var _journal_depth := -1

const CHARACTERS := [
	["Morrow", "Sanitation skeleton. Patient, practical, one chipped front tooth. Woke in the municipal morgue twelve years ago.", ""],
	["Dot Wren", "Radio dispatcher and closest friend. Sharp, affectionate, impatient with bureaucracy.", ""],
	["Pip", "A small brass rat with one blue eye. Scurries toward lost things nearby and waits by them. Pet him to make him look further.", "pip_rescued"],
	["Superintendent Vale", "Immaculate coat, white gloves, and a sincere fear of what the city might remember.", "met_vale"],
	["The Undertone", "Millions of discarded echoes. It listens. It wants to be heard.", "heard_voice"],
]

const TUTORIALS := [
	["Sight and hiding", "An eye at the top of the screen opens as something notices you. Crouch, switch the lamp off, keep behind walls, or climb into a locker.", ""],
	["Pressure manifolds", "Every valve changes every gauge. Read the brass diagram: supply, branches and what each outlet draws. Bring all gauges into their bands, then commit. Too much pressure bursts a seal.", ""],
	["Brass and the workbench", "Salvage fittings in side wings, finish a district's scenes, and complete optional maintenance jobs for more. Spend them at any maintenance station.", ""],
	["Moving", "Mouse or right stick looks around. Walking and crouching are quiet. Running is noticeable. There is no jump button: Morrow steps over low obstacles by himself.", ""],
	["Noise", "Enemies investigate where they HEARD you, not where you are. The sound-wave icon warns when you are noticeable or loud.", ""],
	["Repair", "Repair tape restores one bone segment. Maintenance stations restore everything, refill sealant and save.", ""],
	["Pipe wrench", "Turns valves and opens panels. Use to swing. A Ragpicker with its coats up swallows the blow; hit while they hang open (it has not noticed you, or it missed, or you blocked). A second hit on a staggered one disperses it. Hold aim to guard; guard just as a blow lands to parry. Dodge steps clear.", "wrench"],
	["Helmet lamp", "Never runs out. Holds Knucklers back when pointed at them. Ragpickers can see it.", ""],
	["Detachable hand", "Use a marked opening. The hand crawls through low ducts, pulls switches and carries one small key. Press the hand button to return.", "hand"],
	["Pressure hose", "Connect at a blue outlet, then aim and use. Reaches 12 metres. Clears sludge, turns wheels, pushes small enemies.", "hose"],
	["Resonance tuner", "Select it and stand near a speaker or signal source. Municipal transmitters read: low STEADY, middle PULSING, high SILENT.", "tuner"],
	["Sealant gun", "Fires at marked cracks and joints. Six charges, refilled at stations. A sealed water path keeps the Undertone out for 30 seconds.", "sealant"],
]

func _init(u) -> void:
	ui = u
	process_mode = Node.PROCESS_MODE_ALWAYS

func title() -> void:
	ui.close_all()
	ui.push(TitleScreen.new(ui, self))

# ---------------------------------------------------------------- starting a shift
## Starting fresh replaces the Continue record, so ask first and keep a backup of it.
func _replacing_save(what: String, start: Callable) -> void:
	if not Game.has_save("auto"):
		start.call()
		return
	ui.confirm("Replace current shift?",
		"%s will replace the checkpoint used by Continue (%s).\n\nThe old checkpoint is kept under Load as \"Previous shift\". Manual save slots are not touched." % [what, Game.describe_save("auto")],
		"Start new shift", func():
			Game.backup_auto()
			start.call())

func new_game_menu() -> void:
	var box: VBoxContainer = ui.open_modal("Choose your shift", 900, "FORM NS-01")
	ui.text_line(box, "Difficulty can be changed at any maintenance station.", 17, T.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var cards := [
		["Story", "Six bone segments. Slower enemies and longer warnings.", "RELIEF SHIFT"],
		["Standard", "Four segments. The shift as intended.", "REGULAR SHIFT"],
		["Night Shift", "Faster enemies and less repair tape.", "HAZARD SHIFT"],
	]
	for i in 3:
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 150
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		row.add_child(col)
		T.label(col, Loc.translate(cards[i][2]), T.MONO, 13, T.AMBER)
		T.wrapped(col, Loc.translate(cards[i][1]), T.BODY, 17, T.BONE, 240).custom_minimum_size.y = 62
		ui.button(col, cards[i][0], func():
			_replacing_save("A new shift", func(): ui.main.new_game(i)), i == 1, "Primary" if i == 1 else "")
	ui.button(box, "Back", ui.close_modal)

func chapter_menu() -> void:
	var box: VBoxContainer = ui.open_modal("Chapter Select", 1040, "ROUTE BOARD")
	ui.text_line(box, "Starts with the tools you would have by then.", 17, T.MUTED)
	var all: Array = []
	for chapter in Game.LEVEL_IDS:
		if Game.INTERLUDES.has(chapter):
			all.append(Game.INTERLUDES[chapter])
		all.append(chapter)
	all.insert(all.find("ch6"), "b1")
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	box.add_child(cols)
	var lists: Array = []
	for c in 2:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 5)
		cols.add_child(v)
		lists.append(v)
	var half := ceili(all.size() / 2.0)
	for i in all.size():
		var id: String = all[i]
		var b: Button = ui.button(lists[0 if i < half else 1], Game.LEVEL_NAMES[id], func():
			_replacing_save("Chapter Select", func(): ui.main.start_chapter(id)), i == 0)
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size.y = 52
	ui.button(box, "Back", ui.close_modal)

func load_menu() -> void:
	var box: VBoxContainer = ui.open_modal("Load", 860, "SHIFT RECORDS")
	var first := true
	for slot in ["auto", "1", "2", "3", "final", "previous"]:
		if slot in ["final", "previous"] and not Game.has_save(slot):
			continue
		var nm: String = {"auto": "Last checkpoint", "final": "Before the final choice", "previous": "Previous shift"}.get(slot, Loc.translate("Slot %s") % slot)
		var b: Button = ui.button(box, Loc.translate("%s:  %s") % [Loc.translate(nm), Game.describe_save(slot)], func():
			if ui.main.playing():
				ui.confirm("Load this record?", "Progress since your last checkpoint will be lost.", "Load", func(): ui.main.load_slot(slot))
			else:
				ui.main.load_slot(slot))
		b.disabled = not Game.has_save(slot)
		if first and not b.disabled:
			ui.grab_later(b)
			first = false
	var back: Button = ui.button(box, "Back", ui.close_modal)
	if first:
		ui.grab_later(back)

func credits_menu() -> void:
	var box: VBoxContainer = ui.open_modal("Credits", 760, "PERSONNEL")
	for pair in [
		["LAST SHIFT BELOW", "A third-person survival horror adventure set under Brindlewick."],
		["World art and sound", "Models, textures and sound effects generated by the source scripts in tools/."],
		["Engine", "Godot Engine 4.4.1 (MIT licence). godotengine.org/license"],
		["Typefaces (SIL Open Font License 1.1)", "Big Shoulders and Big Shoulders Stencil · Barlow · IBM Plex Mono · IBM Plex Sans Arabic · Courier Prime · Caveat. Licence texts are in assets/fonts/."],
	]:
		T.label(box, Loc.translate(pair[0]).to_upper(), T.HEADING, 21, T.AMBER)
		ui.text_line(box, pair[1], 17)
	ui.button(box, "Back", ui.close_modal, true)

# ---------------------------------------------------------------- pause and station
func pause_menu() -> void:
	var box: VBoxContainer = ui.open_modal("Shift Paused", 520, "VALVE CLOSED")
	T.label(box, Loc.translate(Game.LEVEL_NAMES[Game.level_id]), T.TYPE, 17, T.TEAL)
	ui.button(box, "Resume", ui.close_modal, true, "Primary")
	ui.button(box, "Journal", func():
		ui.close_modal()
		journal())
	ui.button(box, "Settings", settings_menu)
	ui.button(box, "Restart from checkpoint", func():
		ui.confirm("Restart from checkpoint?", "Anything since the last checkpoint will be undone. Found objects are kept.", "Restart", func(): ui.main.reload_checkpoint()))
	ui.button(box, "Load a save", load_menu)
	ui.button(box, "Return to main menu", func():
		ui.confirm("Return to main menu?", "Progress since the last checkpoint will be lost.", "Leave shift", func(): ui.main.to_title()))
	ui.button(box, "Quit game", func():
		ui.confirm("Quit the game?", "Progress since the last checkpoint will be lost.", "Quit", func(): Sfx.quit_game()), false, "Danger")

func station_menu() -> void:
	Game.rest()
	Sfx.play("solve", -8.0)
	_station()

func _station() -> void:
	var names := ["Story", "Standard", "Night Shift"]
	var opts: Array = []
	for i in 3:
		var slot := str(i + 1)
		var write := func():
			ui.main.checkpoint()
			Game.save_to(slot)
			ui.toast(Loc.translate("Shift recorded in slot %s.") % slot)
		opts.append([Loc.translate("Save to slot %s   (%s)") % [slot, Game.describe_save(slot)], func():
			_station()
			if Game.has_save(slot):
				ui.confirm(Loc.translate("Overwrite slot %s?") % slot, Loc.translate("It currently holds: %s") % Game.describe_save(slot), "Overwrite", func():
					write.call()
					ui.close_modal()
					_station())
			else:
				write.call()
				ui.close_modal()
				_station()])
	opts.append([Loc.translate("Difficulty: %s  (change)") % Loc.translate(names[Game.difficulty]), func():
		Game.set_difficulty((Game.difficulty + 1) % 3)
		_station()])
	opts.append([Loc.translate("Workbench  (%d brass fittings)") % Game.parts, workbench_menu])
	opts.append(["Back to work", Callable()])
	ui.choice("Maintenance Station", "Bones re-seated, sealant refilled.", opts, 720, "STATION LOG")

func workbench_menu() -> void:
	var opts: Array = []
	for id in Game.UPGRADES:
		var u: Array = Game.UPGRADES[id]
		var mark := Loc.translate("fitted") if id in Game.upgrades else Loc.translate("%d fittings") % u[1]
		opts.append([Loc.translate("%s  [%s]  -  %s") % [Loc.translate(u[0]), mark, Loc.translate(u[2])], func():
			if Game.buy(id):
				Sfx.play("solve")
				ui.toast(Loc.translate(u[0]) + Loc.translate(" fitted."))
				ui.main.checkpoint()
			elif not id in Game.upgrades:
				Sfx.play("wrong")
				ui.toast("Not enough brass fittings.")
			workbench_menu()])
	opts.append(["Back", _station])
	ui.choice("Workbench", "%d brass fittings. Salvage more in the side wings." % Game.parts, opts, 900, "PARTS STORE")

func settings_menu() -> void:
	ui.push(SettingsScreen.new(ui, self))

func _input(event: InputEvent) -> void:
	if _rebinding != "":
		var ok: bool = (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventJoypadButton and event.pressed) \
			or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.6)
		if not ok:
			return
		if not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
			Settings.rebind(_rebinding, event)
		if is_instance_valid(_rebind_button):
			_rebind_button.text = Settings.key_label(_rebinding)
		_rebinding = ""
		get_viewport().set_input_as_handled()
		return
	if ui.main == null or ui.cine.visible:
		return
	# Letters typed into a search box are text, not hotkeys. Escape still backs out.
	if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit and event.physical_keycode != KEY_ESCAPE:
		return
	if event.is_action_pressed("pause") or (event.is_action_pressed("ui_cancel") and ui.modal_open()):
		if ui.modal_open():
			# In game every dialog can be backed out of; on the title only sub-screens can.
			if ui.main.playing() or ui._modals.size() > 1:
				ui.close_modal()
		elif ui.main.playing():
			pause_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal") and ui.main.playing() and not ui.directing():
		if not ui.modal_open():
			journal()
		elif _journal_depth == ui._modals.size():
			ui.close_modal()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- journal
func journal() -> void:
	var level = ui.main.level
	if level == null:
		return
	ui.push(JournalScreen.new(ui, self, level))
	_journal_depth = ui._modals.size()

# ---------------------------------------------------------------- puzzle panels
## Signal relay: match the target waveform with three labelled settings.
## `relay` keeps the coil positions and wrong sends between visits: {"state": [..], "wrong": n}.
func relay_panel(relay: Dictionary, on_solved: Callable) -> void:
	var box: VBoxContainer = ui.open_modal("Signal Relay", 720, "PANEL R-5")
	ui.text_line(box, "Send the true municipal signal, the one the inspection office taught you to trust. Coils step each band they reach: silent, steady, pulsing. A true carrier also slows the sweep. The sweep is held while this panel is open.")
	var state: Array = relay["state"]
	var wave := Control.new()
	# The waveform spans whatever width the panel ended up with on this screen.
	var wave_w := minf(660.0, ui.get_viewport().get_visible_rect().size.x - 170.0)
	wave.custom_minimum_size = Vector2(maxf(wave_w, 240.0), 126)
	wave.draw.connect(func():
		wave.draw_rect(Rect2(Vector2.ZERO, wave.size), Color(0.02, 0.04, 0.04))
		var span := maxf(wave.size.x - 100.0, 50.0)
		for band in 3:
			var mid := 21.0 + band * 42.0
			var pts := PackedVector2Array()
			for x in 331:
				var y := 0.0
				if state[band] == 1:
					y = sin(x * 0.19)
				elif state[band] == 2 and fmod(x / 55.0, 1.0) < 0.5:
					y = sin(x * 0.57)
				pts.append(Vector2(90.0 + float(x) / 330.0 * span, mid - y * 15.0))
			wave.draw_polyline(pts, T.TEAL, 2.5)
			wave.draw_string(T.MONO, Vector2(10, mid + 5), Loc.translate(RelayRules.BANDS[band]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, T.BONE))
	box.add_child(wave)
	var signal_shown := func(st: Array) -> String:
		return "  /  ".join(range(RelayRules.BANDS.size()).map(func(b): return "%s %s" % [Loc.translate(RelayRules.BANDS[b]), Loc.translate(RelayRules.STATES[st[b]])]))
	var readout: Label = ui.text_line(box, Loc.translate("Sending:  ") + signal_shown.call(state), 20, ui.YELLOW)
	var card: Label = ui.text_line(box, Loc.translate("Training card:  ") + signal_shown.call(RelayRules.TARGET) + Loc.translate(".  Only coil A reaches LOW."), 18)
	card.visible = Game.difficulty == 0 or relay["wrong"] >= 2
	var refresh := func():
		readout.text = Loc.translate("Sending:  ") + signal_shown.call(state)
		wave.queue_redraw()
	var coils := HBoxContainer.new()
	var actions := HBoxContainer.new()
	for row in [coils, actions]:
		row.add_theme_constant_override("separation", 9)
		box.add_child(row)
	for i in 3:
		ui.button(coils, Loc.translate("Coil %s\n%s") % [RelayRules.COILS[i], " + ".join(RelayRules.WIRING[i].map(func(b): return Loc.translate(RelayRules.BANDS[b])))], func():
			RelayRules.turn(state, i)
			Sfx.play("valve", -10.0, 1.0 + i * 0.15)
			refresh.call(), i == 0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(actions, "Transmit", func():
		if RelayRules.solved(state):
			ui.close_modal()
			on_solved.call()
			return
		relay["wrong"] += 1
		Sfx.play("wrong")
		var voice := RelayRules.false_voice(state)
		if voice != "":
			ui.toast(Loc.translate("That is the voice from speaker %s. Something on the line answers in it.") % voice)
		elif relay["wrong"] == 1:
			ui.toast("Dot: \"Trust the pattern, not the voice. You learned it at the inspection office.\"", 5.0)
		else:
			ui.toast("The relay buzzes. The training card is up.")
		card.visible = card.visible or relay["wrong"] >= 2, false, "Primary").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(actions, "Reset coils", func():
		state.assign(RelayRules.START)
		refresh.call()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(actions, "Step away", func(): ui.close_modal()).size_flags_horizontal = Control.SIZE_EXPAND_FILL

## Timeline: place three labelled maintenance tags in order.
func timeline_panel(on_solved: Callable) -> void:
	var box: VBoxContainer = ui.open_modal("Reconstruct the Final Day", 820, "INCIDENT FILE")
	ui.text_line(box, "Place the three tags in the order they happened. Change them as often as you like.")
	var tags := ["(empty)", "THE TRUTH - Morrow shuts down the Separator", "THE ALARM - Morrow orders an evacuation", "THE CHOICE - Vale asks him to keep it running"]
	var picks := [0, 0, 0]
	for i in 3:
		var holder := {}
		holder["b"] = ui.button(box, "%d. %s" % [i + 1, Loc.translate(tags[0])], func():
			picks[i] = (picks[i] + 1) % 4
			holder["b"].text = "%d. %s" % [i + 1, Loc.translate(tags[picks[i]])], i == 0)
	ui.button(box, "Check the timeline", func():
		if picks == [2, 3, 1]:
			ui.close_modal()
			on_solved.call()
		else:
			Sfx.play("wrong", -6.0)
			ui.toast("That is not how it happened. The alarm came first."), false, "Primary")
	ui.button(box, "Step away", func(): ui.close_modal())
