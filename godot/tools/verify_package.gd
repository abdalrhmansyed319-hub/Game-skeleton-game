# Drives an EXPORTED package: menu, all 13 locations (with save/reload), presets, Auto, 3 endings.
# Needs a display. Overwrites local save slot "pkg" and the graphics settings.
#   ./LastShiftBelow.x86_64 --script /abs/path/verify_package.gd -- --out=/tmp/shots [--only=ch1,ch2,rest]
# Env: NO_PRESETS=1 skips the preset sweep (low-memory machines). --only=... runs those locations;
# "rest" adds presets, Auto and endings.
extends SceneTree
## External driver for an exported package (--script). Nothing here ships with the game.
var main
var G; var S; var U; var P
var checks := 0
var failures := 0
var out := ""
var only := ""

func mem() -> String:
	var rss := ""
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f != null and f.get_position() < 100000:
		var l := f.get_line()
		if l == "":
			break
		if l.begins_with("VmRSS"):
			rss = l.get_slice(":", 1).strip_edges()
	return "rss=%s static=%dMB video=%dMB nodes=%d" % [rss, OS.get_static_memory_usage() / 1048576,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("PFAIL: " + what)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	# Chapter title card and fade would otherwise hide the world being checked.
	if main.level != null and name != "menu":
		U.transition.visible = false
		main._fade.color.a = 0.0
		await frames(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var colours := {}
	for y in range(0, img.get_height(), 9):
		for x in range(0, img.get_width(), 9):
			colours[img.get_pixel(x, y).to_rgba32()] = true
	check(colours.size() > 40, "%s draws a picture (%d colours)" % [name, colours.size()])
	if out != "":
		img.save_png(out + "/" + name + ".png")

func buttons() -> Array:
	return U.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text)

func skip() -> void:
	if U.directing():
		U.director.skip_all()
	if U.cine.visible:
		U.cine.finish()
	U.flush_dialogue()
	U.close_all()

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_run.call_deferred()

func _run() -> void:
	G = root.get_node("Game"); S = root.get_node("Settings"); U = root.get_node("UI"); P = root.get_node("Perf")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scripts/Main.gd").new()
	main.name = "Main"
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	root.add_child(main)
	await frames(8)
	print("PKG renderer=%s driver=%s adapter=%s os=%s gfx=%s preset=%s" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(), OS.get_name(), S.values["gfx_mode"], S.values["auto_preset"]])
	check(P.renderer == RenderingServer.get_current_rendering_method(), "Perf sees the active renderer")
	check(buttons().size() >= 4, "main menu buttons: %s" % str(buttons()))
	print("PKG menu ", buttons())
	await shot("menu")
	print("PKG mem menu ", mem())

	for id in ["prologue", "ch1", "ch2", "ch3", "ch4", "ch5", "ch6", "i1", "i2", "i3", "i4", "i5", "b1"]:
		if only != "" and not id in only.split(","):
			continue
		main.start_chapter(id)
		await frames(4)
		skip()
		await frames(6)
		check(main.level != null and main.level.id == id and main.level.player != null and G.health > 0, "chapter " + id)
		await shot("chapter_" + id)
		check(G.save_to("pkg") and G.read_save("pkg").get("level_id") == id, "save " + id)
		main.load_slot("pkg")
		await frames(4)
		skip()
		check(main.level.id == id, "reload " + id)
		print("PKG chapter ", id, " ok")
		print("PKG mem ", id, " ", mem())

	if only != "" and not "rest" in only.split(","):
		print("PKG RESULT %d checks, %d failures" % [checks, failures])
		root.get_node("Sfx").quit_game(1 if failures > 0 else 0)
		return
	main.start_chapter("ch2")
	await frames(4)
	skip()
	var scales := []
	for i in (0 if OS.has_environment("NO_PRESETS") else 5):
		S.apply_preset(i)
		await frames(6)
		scales.append(root.scaling_3d_scale)
		var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
		check(is_equal_approx(root.scaling_3d_scale, S.PRESETS[i]["render_scale"]), "preset %d render scale" % i)
		check(main.level.env.ssr_enabled == (forward and S.PRESETS[i]["ssr"]), "preset %d reflections" % i)
		check(main.level.env.volumetric_fog_enabled == (forward and S.PRESETS[i]["fog"]), "preset %d fog" % i)
		check(S.preset_index() == i, "preset %d identified" % i)
		await shot("preset_%d" % i)
		print("PKG preset %d scale=%.2f msaa=%d draws=%d" % [i, root.scaling_3d_scale, root.msaa_3d, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	S.set_v("gfx_mode", "auto")
	await frames(6)
	check(P.is_auto() and is_equal_approx(S.values["render_scale"], P.controller.scale), "Auto mode takes over")
	print("PKG auto: ", P.last_change)

	for which in ["return", "preserve", "purge"]:
		main.start_chapter("ch6")
		await frames(4)
		skip()
		for f in ["vale_safe", "pressure", "relay", "barrier"]:
			G.flags[f] = true
		main.end_game(which)
		await frames(4)
		await shot("ending_" + which)
		U.director.finish()
		await frames(4)
		check(U.cine.visible, "epilogue " + which)
		U.cine.finish()
		await frames(4)
		check(U.cine.visible, "credits " + which)
		U.cine.finish()
		await frames(4)
		check(U.modal_open() and G.ending == which, "end menu " + which)
		await shot("endmenu_" + which)
		U.close_all()
		print("PKG ending ", which, " done")
	main.to_title()
	await frames(8)
	check(buttons().size() >= 4, "back to main menu")
	print("PKG RESULT %d checks, %d failures" % [checks, failures])
	root.get_node("Sfx").quit_game(1 if failures > 0 else 0)
