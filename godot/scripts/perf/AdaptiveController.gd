extends RefCounted
## The Auto mode decision logic. No engine calls: it is fed frame times and returns decisions, so it
## can be tested with synthetic data (tests/PerfSystems.gd).
##
## Order of sacrifice: render scale first (down to a floor), then one preset. Recovery is slower
## than reduction, and a level that failed once is not retried for a long while.

const Presets := preload("res://scripts/perf/GraphicsPresets.gd")

const WINDOW := 1.0            # seconds of frames judged together
const SLOW := 1.18             # median above budget * SLOW counts as a bad window
const BAD_WINDOWS := 3         # consecutive bad windows before reducing
const GOOD_WINDOWS := 15       # consecutive comfortable windows before restoring
const COOL_DOWN := 5.0         # wait after a reduction
const COOL_UP := 20.0          # wait after any change before restoring (reductions are not held back)
const PROBATION := 30.0        # a restore that fails within this time is remembered
const BLOCK_TIME := 300.0
const SCALE_FLOOR := 0.5
const STEP_DOWN := 0.1
const STEP_UP := 0.05

var preset := 1
var scale := 0.75
var ceiling := 2               # highest preset Auto may reach on this machine
var target_fps := 60.0
var reason := ""

var _frames: Array[float] = []
var _window_t := 0.0
var _bad := 0
var _good := 0
var _cool := 0.0
var _hold_up := 0.0
var _clock := 0.0
var _last_up := -1000.0
var _blocked := {}             # "preset:scale" -> time it may be tried again

func setup(start_preset: int, max_preset: int, fps: float, start_scale := -1.0) -> void:
	ceiling = clampi(max_preset, 0, Presets.LIST.size() - 1)
	preset = clampi(start_preset, 0, ceiling)
	scale = start_scale if start_scale > 0.0 else base_scale(preset)
	scale = clampf(scale, SCALE_FLOOR, base_scale(preset))
	target_fps = fps
	reset_window()

func base_scale(p: int) -> float:
	return float(Presets.LIST[p]["render_scale"])

func budget_ms() -> float:
	return 1000.0 / maxf(1.0, target_fps)

## Call on loading, pausing, focus loss etc. so those frames are never judged.
func reset_window(grace := 0.0) -> void:
	_frames.clear()
	_window_t = 0.0
	_bad = 0
	_good = 0
	_cool = maxf(_cool, grace)

## frame_ms: wall time of the last frame. gpu_ms: measured GPU time, or <= 0 if unavailable.
## Returns {} or {"action": "scale"|"preset", "up": bool}.
func feed(frame_ms: float, gpu_ms := -1.0) -> Dictionary:
	var dt := frame_ms / 1000.0
	_clock += dt
	_hold_up -= dt
	if frame_ms > 4000.0:      # a stall (load, debugger, sleep), not rendering cost
		reset_window(2.0)
		return {}
	if _cool > 0.0:
		_cool -= dt
		return {}
	_frames.append(frame_ms)
	_window_t += dt
	if _window_t < WINDOW or _frames.size() < 3:
		return {}
	var sorted := _frames.duplicate()
	sorted.sort()
	var median: float = sorted[int(sorted.size() / 2.0)]   # isolated spikes cannot move a median
	_frames.clear()
	_window_t = 0.0
	var budget := budget_ms()
	if median > budget * SLOW:
		_bad += 1
		_good = 0
		if _bad >= BAD_WINDOWS:
			return _reduce(median)
		return {}
	_bad = 0
	# With vsync or a limiter, frame time cannot show headroom: use GPU time when we have it.
	var roomy: bool = median <= budget * 1.05 and (gpu_ms <= 0.0 or gpu_ms < budget * 0.6)
	_good = _good + 1 if roomy else 0
	if _good >= GOOD_WINDOWS and _hold_up <= 0.0:
		return _restore()
	return {}

func _key(p: int, s: float) -> String:
	return "%d:%.2f" % [p, s]

func _reduce(median: float) -> Dictionary:
	var severe := median > budget_ms() * 2.0
	if _clock - _last_up < PROBATION:
		_blocked[_key(preset, scale)] = _clock + BLOCK_TIME
	var floor_s := maxf(SCALE_FLOOR, base_scale(preset) - 0.25)
	var result := {}
	if scale > floor_s + 0.001 and not (severe and preset > 0 and scale < base_scale(preset)):
		scale = maxf(floor_s, scale - (STEP_DOWN * (2.0 if severe else 1.0)))
		result = {"action": "scale", "up": false}
		reason = "Frame time %.0f ms is over the %.0f ms target: render scale lowered to %d%%." % [median, budget_ms(), roundi(scale * 100)]
	elif preset > 0:
		preset -= 1
		scale = base_scale(preset)
		result = {"action": "preset", "up": false}
		reason = "Frame time %.0f ms is over the %.0f ms target: quality reduced to %s." % [median, budget_ms(), Presets.NAMES[preset]]
	else:
		reason = "Already at the lightest settings; %.0f ms per frame is the best this machine manages." % median
	reset_window()
	_cool = COOL_DOWN
	_hold_up = COOL_UP
	return result

func _restore() -> Dictionary:
	var p := preset
	var s := scale
	var kind := ""
	if s < base_scale(p) - 0.001:
		s = minf(base_scale(p), s + STEP_UP)
		kind = "scale"
	elif p < ceiling:
		p += 1
		s = maxf(SCALE_FLOOR, base_scale(p) - 0.1)
		kind = "preset"
	_good = 0
	if kind == "" or _blocked.get(_key(p, s), 0.0) > _clock:
		return {}
	preset = p
	scale = s
	_last_up = _clock
	_cool = 2.0
	_hold_up = COOL_UP
	reason = "Performance has been steady: %s." % ("render scale raised to %d%%" % roundi(s * 100) if kind == "scale" else "quality raised to %s" % Presets.NAMES[p])
	return {"action": kind, "up": true}
