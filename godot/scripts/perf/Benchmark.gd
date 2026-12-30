extends Node
## Repeatable performance benchmark. Loads representative scenes, holds the camera still and
## records real (wall clock) frame times plus engine counters. Works on any build of the game.
##
## In an exported build:   LastShiftBelow -- --benchmark [--preset=N] [--frames=N] [--out=FILE]
## From the editor:        godot --path godot res://tests/Bench.tscn -- --preset=2
## preset: index into Settings.PRESETS, or -1 to keep the player's current settings.

const SCENES := [
	["main_menu", ""],
	["prologue", "prologue"],
	["busy_ch3", "ch3"],
	["combat_ch2", "ch2"],
	["particles_bell", "b1"],
	["finale_ch6", "ch6"],
]

var main
var _warm := 30
var _frames := 90
var _preset := -1
var _out := "user://benchmark.json"
var _shots := ""
var _only := ""
var _max_seconds := 25.0
const KEEP := ["user://settings.cfg", "user://save_auto.json", "user://save_auto.json.bak"]
var _backup := {}    # the run must not cost the player their checkpoint or settings

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--preset="): _preset = int(v)
		elif a.begins_with("--frames="): _frames = maxi(10, int(v))
		elif a.begins_with("--warmup="): _warm = maxi(1, int(v))
		elif a.begins_with("--out="): _out = v
		elif a.begins_with("--shots="): _shots = v
		elif a.begins_with("--scenes="): _only = v
		elif a.begins_with("--max-seconds="): _max_seconds = float(v)
	_run.call_deferred()

func _idle(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _restore_files() -> void:
	for f in KEEP:
		if _backup.has(f):
			FileAccess.open(f, FileAccess.WRITE).store_buffer(_backup[f])
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)

func _run() -> void:
	for f in KEEP:
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)
	await _idle(3)
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if _preset >= 0:
		Settings.apply_preset(_preset)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var report := {
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "threads": OS.get_processor_count(),
		"ram_mb": int(OS.get_memory_info().get("physical", 0) / 1048576),
		"os": OS.get_name(), "window": str(DisplayServer.window_get_size()),
		"preset": _preset, "scenes": {},
	}
	for entry in SCENES:
		var label: String = entry[0]
		if _only != "" and not label in _only.split(","):
			continue
		var load_ms := 0.0
		var t0 := Time.get_ticks_usec()
		if entry[1] == "":
			main.to_title()
		else:
			main.start_chapter(entry[1])
		load_ms = (Time.get_ticks_usec() - t0) / 1000.0
		await _idle(2)
		var first_frames_ms := (Time.get_ticks_usec() - t0) / 1000.0
		if UI.has_method("directing") and UI.directing():
			UI.director.skip_all()
		if UI.cine.visible:
			UI.cine.finish()
		if entry[1] != "":
			UI.close_all()
			_frame_combat(label)
		# Auto mode must not change settings in the middle of a measurement.
		var auto := get_node_or_null("/root/Perf")
		if auto:
			auto.hold_adaptation(true)
		await _idle(_warm)
		var times: Array[float] = []
		var cpu_r := 0.0
		var gpu_r := 0.0
		var proc := 0.0
		var phys := 0.0
		var started := Time.get_ticks_usec()
		var last := started
		while times.size() < _frames:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			cpu_r += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
			gpu_r += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			if (now - started) / 1000000.0 > _max_seconds and times.size() >= 12:
				break
		var n := times.size()
		var sorted := times.duplicate()
		sorted.sort()
		var total := 0.0
		for t in times:
			total += t
		var worst := maxi(1, int(ceil(n * 0.01)))
		var worst_total := 0.0
		for i in worst:
			worst_total += sorted[n - 1 - i]
		var median: float = sorted[int(n / 2.0)]
		var spikes := 0
		for t in times:
			if t > median * 1.5 + 4.0:
				spikes += 1
		report["scenes"][label] = {
			"frames": n,
			"avg_ms": snappedf(total / n, 0.01), "avg_fps": snappedf(1000.0 * n / total, 0.01),
			"median_ms": snappedf(median, 0.01),
			"p95_ms": snappedf(sorted[mini(n - 1, int(n * 0.95))], 0.01),
			"max_ms": snappedf(sorted[n - 1], 0.01),
			"low1_fps": snappedf(1000.0 / (worst_total / worst), 0.01),
			"spikes": spikes,
			"render_cpu_ms": snappedf(cpu_r / n, 0.01), "gpu_ms": snappedf(gpu_r / n, 0.01),
			"process_ms": snappedf(proc / n, 0.01), "physics_ms": snappedf(phys / n, 0.01),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
			"texture_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
			"static_mem_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"load_ms": snappedf(load_ms, 0.1), "first_frames_ms": snappedf(first_frames_ms, 0.1),
		}
		print("BENCH ", label, " ", JSON.stringify(report["scenes"][label]))
		if _shots != "":
			DirAccess.make_dir_recursive_absolute(_shots)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, label])
		_write(report)
	print("BENCH done -> ", ProjectSettings.globalize_path(_out))
	_restore_files()
	Sfx.quit_game()

## Same viewpoint every run; in the combat scene, stand in front of a live enemy.
func _frame_combat(label: String) -> void:
	if label != "combat_ch2" or main.level.enemies.is_empty():
		return
	var e: Node3D = main.level.enemies[0]
	var at: Vector3 = e.global_position
	for off in [Vector3(0, 0, 3.5), Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0), Vector3(0, 0, -3.5)]:
		var p: Vector3 = at + off
		if main.level.walkable(main.level.to_cell(p)):
			var d: Vector3 = at - p
			main.level.player.teleport(p, atan2(-d.x, -d.z))
			Game.health = 99
			return

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_restore_files()

func _write(report: Dictionary) -> void:
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(report, "  "))
