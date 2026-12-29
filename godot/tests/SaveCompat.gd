extends Node
## Loads saves and settings written by earlier builds (tests/fixtures/saves/<build>) in this one.
##   main  = 615d7e8 (0.9)   v100 = dd480f1   v101 = be408d2
##   enjoy = 3fc4f98         perf = 657d5e8
##   godot --headless --fixed-fps 60 --path godot res://tests/SaveCompat.tscn
## Overwrites local save slots and settings, like the other tests.

const DIR := "res://tests/fixtures/saves/"
## Graphics mode each build's settings file must migrate to (see tests/fixtures/saves/README.md).
const EXPECT_MODE := {"main": "low", "v100": "custom", "v101": "auto", "enjoy": "auto", "perf": "auto"}

var main
var checks := 0
var failures := 0

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func press(prefix: String) -> bool:
	for b in UI.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text.begins_with(prefix):
			b.pressed.emit()
			await frames(2)
			return true
	return false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.name = "Main"
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(3)
	var defaults := Settings.values.duplicate(true)
	for build in EXPECT_MODE:
		print("== " + build)
		var from: String = DIR + build + "/"
		for f in DirAccess.get_files_at(from):
			if f.ends_with(".bak"):
				continue
			var out := FileAccess.open("user://" + f, FileAccess.WRITE)
			out.store_buffer(FileAccess.get_file_as_bytes(from + f))
			out.close()
		Settings.values = defaults.duplicate(true)
		Settings.load_settings()
		check(str(Settings.values["gfx_mode"]) == EXPECT_MODE[build], "%s settings migrate to %s, got %s" % [build, EXPECT_MODE[build], Settings.values["gfx_mode"]])
		check(is_equal_approx(Settings.values["sfx"], 0.4), build + " keeps the player's volume")
		if build == "v100":
			check(not Settings.values["ssr"] and is_equal_approx(Settings.values["render_scale"], 0.9), "v100 custom choices kept")
		var slots := Array(DirAccess.get_files_at(from)).filter(func(f): return f.begins_with("save_") and f.ends_with(".json"))
		check(slots.size() == 8, "%s has 8 saves, found %d" % [build, slots.size()])
		for f in slots:
			await verify(build, f.trim_prefix("save_").trim_suffix(".json"))
	print("\n%d checks, %d failures" % [checks, failures])
	Sfx.quit_game(1 if failures > 0 else 0)

func verify(build: String, slot: String) -> void:
	var tag := "%s/%s" % [build, slot]
	var d := Game.read_save(slot)
	check(not d.is_empty(), tag + " readable")
	if d.is_empty():
		return
	main.load_slot(slot)
	await frames(10)
	check(main.level != null and main.level.id == d["level_id"], tag + " opens " + str(d["level_id"]))
	for k in d["flags"]:
		check(Game.flags.has(k), "%s keeps flag %s" % [tag, k])
	check(Game.tools == d["tools"] and Game.collectibles == d["collectibles"], tag + " keeps tools and finds")
	check(Game.tape == int(d["tape"]) and Game.difficulty == int(d["difficulty"]) and Game.health > 0, tag + " keeps tape and difficulty")
	var player = main.level.player
	check(main.level.walkable(main.level.to_cell(player.global_position)), tag + " places Morrow on walkable floor")
	if UI.directing():
		UI.director.skip_all()
	UI.flush_dialogue()
	UI.close_all()
	await frames(3)
	if slot != "ch6_mid":
		return
	# A finale saved before the new relay puzzle existed can still be finished.
	var relay = main.level.find_interact("relay")
	check(relay != null, tag + " relay present")
	if relay == null:
		return
	check(relay.enabled(), tag + " relay usable")
	relay.cb.call()
	await frames(3)
	for coil in ["Coil A", "Coil B", "Coil B", "Coil C", "Coil C"]:
		check(await press(coil), tag + " " + coil)
	check(await press("Transmit"), tag + " transmit")
	await frames(3)
	check(Game.has("relay") and Game.has("pressure") and Game.has("vale_safe"), tag + " relay solved on an old save")
	UI.flush_dialogue()
	UI.close_all()
