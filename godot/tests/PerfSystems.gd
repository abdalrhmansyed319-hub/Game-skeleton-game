extends Node
## Adaptive graphics: hardware classification, Auto decisions (synthetic frame times, not real
## hardware), applying settings to a live level, persistence, rollback and damaged-file recovery.
##   godot --headless --fixed-fps 60 --path godot res://tests/PerfSystems.tscn

const Profile := preload("res://scripts/perf/HardwareProfile.gd")
const Presets := preload("res://scripts/perf/GraphicsPresets.gd")
const Controller := preload("res://scripts/perf/AdaptiveController.gd")
const SettingsScreen := preload("res://scripts/ui/screens/SettingsScreen.gd")
const FILES := ["user://settings.cfg", "user://settings.cfg.revert", "user://settings.cfg.broken",
	"user://save_1.json", "user://save_1.json.bak"]

var main
var steps := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	steps += 1
	if not ok:
		failures += 1
		print("  FAIL: " + what)

func frames(n := 1) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var backup := {}
	for f in FILES:
		if FileAccess.file_exists(f):
			backup[f] = FileAccess.get_file_as_bytes(f)
	var was := Settings.values.duplicate()
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(3)
	classification()
	adaptation()
	await live_settings()
	await persistence()
	saves()
	Settings.values = was
	for f in FILES:
		if backup.has(f):
			FileAccess.open(f, FileAccess.WRITE).store_buffer(backup[f])
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	print("\n%d checks, %d failures" % [steps, failures])
	Sfx.quit_game(1 if failures > 0 else 0)

func tier(adapter: String, type: int, ram := 16000, threads := 12) -> int:
	return Profile.classify({"adapter": adapter, "device_type": type, "ram_mb": ram, "threads": threads,
		"screen": Vector2i(1920, 1080)})["tier"]

func classification() -> void:
	print("== hardware classification")
	var D := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	var I := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	check(tier("llvmpipe (LLVM 15.0.6, 256 bits)", RenderingDevice.DEVICE_TYPE_CPU) == Profile.Tier.VERY_LOW, "software renderer is very low")
	check(tier("", 0) == Profile.Tier.LOW, "unknown device gets the safe preset")
	check(tier("Mystery Accelerator 9000", 0) == Profile.Tier.LOW, "unrecognised device is not trusted")
	check(tier("Intel(R) UHD Graphics 620", I) == Profile.Tier.ENTRY, "modern integrated")
	check(tier("Intel(R) HD Graphics 4000", I) == Profile.Tier.LOW, "old integrated")
	check(tier("NVIDIA GeForce GT 710", D) == Profile.Tier.LOW, "old discrete card")
	check(tier("NVIDIA GeForce GTX 1660", D) == Profile.Tier.MID, "mid card")
	check(tier("NVIDIA GeForce RTX 4070", D) == Profile.Tier.HIGH, "high card")
	check(tier("NVIDIA GeForce RTX 4090", D) == Profile.Tier.ULTRA, "ultra card")
	check(tier("NVIDIA GeForce RTX 4080 Laptop GPU", D) == Profile.Tier.HIGH, "laptop variant is one step down")
	check(tier("NVIDIA GeForce RTX 4090", D, 3000) == Profile.Tier.LOW, "little memory caps the tier")
	check(Profile.classify({"adapter": "NVIDIA GeForce RTX 4090", "device_type": D})["preset"] == 3, "Ultra is never a starting preset")

## Feed `seconds` of identical frames; returns the decisions taken.
func run(c, ms: float, seconds: float, gpu := -1.0) -> Array:
	var out: Array = []
	var t := 0.0
	while t < seconds:
		var d: Dictionary = c.feed(ms, gpu)
		if not d.is_empty():
			out.append(d)
		t += ms / 1000.0
	return out

func adaptation() -> void:
	print("== automatic adaptation (synthetic frame times)")
	var c := Controller.new()
	c.setup(3, 4, 60.0)
	check(run(c, 16.0, 10.0, 14.0).is_empty(), "on target: nothing changes")
	var d := run(c, 25.0, 2.5)
	check(d.is_empty(), "two slow seconds are not enough")
	d = run(c, 25.0, 1.5)
	check(d.size() == 1 and d[0]["action"] == "scale" and not d[0]["up"] and is_equal_approx(c.scale, 0.9), "sustained slowness lowers render scale first")
	check(run(c, 25.0, 4.0).is_empty(), "cooldown holds after a change")
	run(c, 25.0, 60.0)
	check(c.preset < 3, "persistent slowness then lowers the preset")
	run(c, 120.0, 300.0)
	check(c.preset == 0 and c.scale >= Controller.SCALE_FLOOR and c.scale < 0.61, "very slow machine ends at the floor, never below")
	check(run(c, 120.0, 30.0).is_empty(), "nothing left to reduce: stays put")

	c.setup(2, 3, 60.0)
	var spiky: Array = []
	for i in 2000:
		var r: Dictionary = c.feed(400.0 if i % 90 == 0 else 16.0, 12.0)
		if not r.is_empty():
			spiky.append(r)
	check(spiky.is_empty(), "isolated spikes are ignored")
	c.setup(2, 3, 60.0)
	check(run(c, 9000.0, 30.0).is_empty(), "loading stalls are ignored")

	c.setup(2, 3, 60.0, 0.7)
	check(run(c, 16.0, 10.0, 5.0).is_empty(), "recovery waits")
	d = run(c, 16.0, 12.0, 5.0)
	check(d.size() == 1 and d[0]["up"] and is_equal_approx(c.scale, 0.75), "steady headroom restores one small step")
	d = run(c, 30.0, 6.0)
	check(not d.is_empty() and not d[0]["up"], "if the restore hurts it is undone")
	d = run(c, 16.0, 120.0, 5.0)
	check(d.filter(func(x): return x["up"] and c.scale > 0.72).is_empty(), "a step that failed is not retried at once (no oscillation)")

	c.setup(2, 4, 60.0)
	check(run(c, 16.7, 60.0, 14.0).is_empty(), "vsync-locked with a busy GPU does not climb")
	c.setup(1, 2, 60.0)
	run(c, 16.0, 200.0, 4.0)
	check(c.preset == 2, "never climbs above the hardware ceiling")

func live_settings() -> void:
	print("== settings reach the running level")
	Settings.apply_preset(3)
	main.start_chapter("ch2")
	await frames(3)
	if UI.directing():
		UI.director.finish()
	await frames(3)
	var lamps: Array = main.level.find_children("*", "OmniLight3D", true, false)
	var shadowed := lamps.filter(func(l): return l.shadow_enabled).size()
	check(shadowed > 0 and main.level.player.lamp.shadow_enabled, "High casts lamp shadows")
	var particles: Array = main.level.find_children("*", "CPUParticles3D", true, false)
	var amount: int = particles[0].amount
	check(not main.level.find_children("*", "OccluderInstance3D", true, false).is_empty(), "level has wall occluders")
	var omni_budget: int = Smooth.BUDGET[int(Settings.get_v("shadow_quality"))]
	check(shadowed <= omni_budget, "lamp shadows stay within the budget (%d of %d)" % [shadowed, omni_budget])
	Settings.apply_preset(0)
	check(lamps.filter(func(l): return l.shadow_enabled).is_empty() and not main.level.player.lamp.shadow_enabled, "Very Low removes every shadow at once")
	check(particles[0].amount < amount, "Very Low thins particles")
	check(not main.level.env.glow_enabled and not main.level.env.ssr_enabled, "Very Low environment")
	var water: Array = Perf.M.cache.keys().filter(func(k): return k.begins_with("w"))
	check(not water.is_empty() and Perf.M.cache[water[0]].shader == Perf.M.WATER_LITE, "Very Low uses the simple water shader")
	Settings.apply_preset(1)
	check(main.level.player.lamp.shadow_enabled and lamps.filter(func(l): return l.shadow_enabled).is_empty(), "Low keeps only spot shadows")
	Settings.apply_preset(3)
	check(particles[0].amount == amount and lamps.filter(func(l): return l.shadow_enabled).size() == shadowed, "returning to High restores everything")
	check(Perf.M.cache[water[0]].shader == Perf.M.WATER, "full water restored")
	Settings.set_v("fps_limit", 30)
	check(Engine.max_fps == 30 and Engine.physics_ticks_per_second == 60, "30 fps limit")
	Settings.set_v("fps_limit", 120)
	check(Engine.max_fps == 120 and Engine.physics_ticks_per_second == 120, "120 fps limit ticks physics to match")
	Settings.set_v("fps_limit", 0)
	Settings.set_v("gfx_mode", "auto")
	check(Perf.is_auto() and is_equal_approx(Settings.values["render_scale"], Perf.controller.scale), "Auto takes over the detail values")

func persistence() -> void:
	print("== graphics menu, persistence and fallback")
	Settings.apply_preset(2)
	UI.menus.settings_menu()
	await frames(3)
	var page = UI.screens.get_child(UI.screens.get_child_count() - 1)
	page.show_page("Graphics")
	await frames(3)
	page.choose_mode("very_low")
	await frames(3)
	check(Settings.values["gfx_mode"] == "medium" and page.has_changes(), "choosing does not apply")
	page.revert_pending()
	check(not page.has_changes(), "Revert discards the choice")
	page.choose_mode("very_low")
	await frames(3)
	page.apply_pending()
	await frames(3)
	check(page.on_trial() and Settings.values["gfx_mode"] == "very_low" and FileAccess.file_exists(Settings.PATH + ".revert"), "Apply starts a trial")
	page.end_trial(false)
	await frames(3)
	check(Settings.values["gfx_mode"] == "medium" and not FileAccess.file_exists(Settings.PATH + ".revert"), "declining restores")
	page.choose_mode("low")
	await frames(3)
	page.apply_pending()
	page._process(20.0)
	check(Settings.values["gfx_mode"] == "medium", "no answer within 15 s restores")
	page.choose_mode("low")
	await frames(3)
	page.apply_pending()
	page.end_trial(true)
	await frames(2)
	Settings.values["gfx_mode"] = "ultra"
	Settings.load_settings()
	check(Settings.values["gfx_mode"] == "low" and is_equal_approx(Settings.values["render_scale"], 0.75), "kept settings persist")
	page.choose("shadow_quality", 4)
	check(page._pending["gfx_mode"] == "custom", "editing a detail makes the preset Custom")
	page.revert_pending()
	page.restore_graphics_defaults()
	check(page._pending.get("gfx_mode") == "auto", "Restore defaults selects Automatic")
	page.revert_pending()
	UI.close_all()
	await frames(2)

	# A crash during the trial: the marker is still there at the next start.
	Settings.try_graphics({"gfx_mode": "ultra", "msaa": 2, "shadow_size": 8192})
	Settings.recovered_note = ""
	Settings.load_settings()
	check(Settings.values["gfx_mode"] == "low" and Settings.values["shadow_size"] == 1024 and Settings.recovered_note != "", "unconfirmed change is undone at next start")

	var f := FileAccess.open(Settings.PATH, FileAccess.WRITE)
	f.store_string("[options\n\u0001garbage===")
	f.close()
	Settings.recovered_note = ""
	Settings.load_settings()
	check(FileAccess.file_exists(Settings.PATH + ".broken") and Settings.recovered_note != "", "damaged settings file is kept and reported")
	var c := ConfigFile.new()
	c.set_value("options", "fps_limit", "banana")
	c.set_value("options", "gfx_mode", "high")
	c.save(Settings.PATH)
	Settings.values["fps_limit"] = 0
	Settings.load_settings()
	check(Settings.values["fps_limit"] == 0 and Settings.values["gfx_mode"] == "high", "wrong-typed values are ignored")

	# A 1.0 settings file with a chosen Low preset keeps looking like Low.
	c = ConfigFile.new()
	for pair in [["high_quality", false], ["fog", false], ["ssao", false], ["ssr", false], ["msaa", 0], ["render_scale", 0.75], ["shadow_size", 1024], ["vsync", false]]:
		c.set_value("options", pair[0], pair[1])
	c.save(Settings.PATH)
	Settings.values["gfx_mode"] = "auto"
	Settings.load_settings()
	check(Settings.values["gfx_mode"] == "low" and Settings.values["vsync_mode"] == 0, "1.0 settings migrate")

func saves() -> void:
	print("== save safety")
	Game.new_game(1)
	Game.parts = 5
	check(Game.save_to("1"), "save written")
	Game.parts = 9
	Game.save_to("1")
	var f := FileAccess.open(Game.slot_path("1"), FileAccess.WRITE)
	f.store_string("{\"level_id\": \"prolo")
	f.close()
	check(Game.read_save("1").get("parts", -1) == 5.0, "truncated save falls back to the backup")
