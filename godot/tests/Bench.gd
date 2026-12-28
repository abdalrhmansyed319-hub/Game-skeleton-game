extends Node
## Editor/CI wrapper around scripts/perf/Benchmark.gd.
##   godot --path godot --fixed-fps 60 --resolution 1280x720 res://tests/Bench.tscn -- --preset=2

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var main = load("res://scripts/Main.gd").new()
	main.name = "Main"
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	var bench = load("res://scripts/perf/Benchmark.gd").new()
	bench.main = main
	add_child(bench)
