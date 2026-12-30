extends Node3D
## Characters: Blender-built glTF hierarchies (tools/blender/characters.py) animated here.
## Every rig faces -Z.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")

var kind := ""
var parts := {}
var speed := 0.0        # set by the owner to drive the walk cycle
var crouch := 0.0
var head_tilt := 0.0
var talking := false
var _blink := 2.0
var _body_rest := {}
var _phase := 0.0
var _t := 0.0
var _skipped := 0.0
var mood := "neutral"   # neutral, angry, sad, surprised, worried, happy
var look_target := Vector3.INF
var _reset_joints: Array = []
var still := false      # suppresses idle fidgets (sitting, pinned)
var _gesture := ""
var _gesture_t := 0.0
var _gesture_len := 1.0
var _auto := 1.5
var _look := Vector2.ZERO
var _fidget := 6.0
var _amp := 0.0
var stance := ""        # a held combat pose: "guard"
var _clip := ""
var _clip_t := 0.0
var _clip_len := 1.0
var _clip_hold := false
var _from := {}         # pose the running clip blends out of
var _off := {}          # offsets currently layered over the base pose

## Authored combat poses: clip -> [[time 0..1, {joint: rotation offset}]]. "root" moves the whole
## body (position), "squash" scales it. Every clip starts from whatever pose is on screen.
const CLIPS := {
	"morrow": {
		# Anticipation (coil), impact, follow-through, settle.
		"swing": [[0.3, {"arm_r": Vector3(2.7, 0, 0.55), "fore_r": Vector3(1.25, 0, 0), "torso": Vector3(0.14, -0.6, 0), "hips": Vector3(0, -0.25, 0), "arm_l": Vector3(0.55, 0, -0.45), "head": Vector3(0, 0.4, 0), "leg_r": Vector3(-0.25, 0, 0)}],
			[0.45, {"arm_r": Vector3(1.35, 0, -0.45), "fore_r": Vector3(0.2, 0, 0), "torso": Vector3(-0.34, 0.55, 0), "hips": Vector3(0, 0.25, 0), "arm_l": Vector3(-0.3, 0, -0.35), "head": Vector3(0.05, -0.35, 0), "leg_l": Vector3(0.4, 0, 0), "shin_l": Vector3(-0.35, 0, 0), "root": Vector3(0, -0.07, -0.16)}],
			[0.65, {"arm_r": Vector3(0.35, 0, -0.75), "fore_r": Vector3(0.3, 0, 0), "torso": Vector3(-0.3, 0.72, 0), "hips": Vector3(0, 0.25, 0), "head": Vector3(0.05, -0.45, 0), "leg_l": Vector3(0.35, 0, 0), "shin_l": Vector3(-0.3, 0, 0), "root": Vector3(0, -0.06, -0.14)}],
			[1.0, {}]],
		"block": [[0.2, {"arm_r": Vector3(1.0, 0, -0.55), "fore_r": Vector3(1.9, 0, -0.3), "arm_l": Vector3(0.85, 0, 0.45), "fore_l": Vector3(1.85, 0, 0.3), "torso": Vector3(0.34, 0, 0), "head": Vector3(-0.25, 0, 0), "root": Vector3(0, -0.04, 0.14)}],
			[1.0, {}]],
		"parry": [[0.25, {"arm_r": Vector3(2.0, 0, 0.3), "fore_r": Vector3(0.6, 0, 0), "torso": Vector3(-0.3, 0.5, 0), "arm_l": Vector3(0.4, 0, -0.6), "leg_l": Vector3(0.3, 0, 0), "root": Vector3(0, -0.05, -0.12)}],
			[1.0, {}]],
		"dodge": [[0.35, {"torso": Vector3(-0.75, 0, 0), "head": Vector3(0.45, 0, 0), "arm_l": Vector3(-0.5, 0, -0.55), "arm_r": Vector3(-0.3, 0, 0.55), "leg_l": Vector3(1.15, 0, 0), "shin_l": Vector3(-1.6, 0, 0), "leg_r": Vector3(0.1, 0, 0), "shin_r": Vector3(-0.9, 0, 0), "root": Vector3(0, -0.34, 0)}],
			[0.75, {"torso": Vector3(-0.4, 0, 0), "leg_l": Vector3(0.6, 0, 0), "shin_l": Vector3(-0.8, 0, 0), "root": Vector3(0, -0.16, 0)}], [1.0, {}]],
		"hurt": [[0.18, {"torso": Vector3(0.55, 0.3, 0.18), "head": Vector3(0.5, -0.2, 0.2), "arm_l": Vector3(0.8, 0, -1.0), "arm_r": Vector3(0.6, 0, 0.9), "fore_l": Vector3(0.9, 0, 0), "leg_r": Vector3(-0.45, 0, 0), "shin_r": Vector3(-0.5, 0, 0), "root": Vector3(0, -0.06, 0.12)}],
			[0.55, {"torso": Vector3(-0.4, -0.1, 0), "head": Vector3(-0.3, 0, 0), "arm_l": Vector3(0.3, 0, -0.35), "arm_r": Vector3(0.3, 0, 0.35), "leg_l": Vector3(0.5, 0, 0), "shin_l": Vector3(-0.8, 0, 0), "root": Vector3(0, -0.18, 0)}],
			[1.0, {}]],
	},
	"ragpicker": {
		"windup": [[0.55, {"body": Vector3(0.38, -0.2, 0), "head": Vector3(0.35, 0, 0), "arm0": Vector3(2.5, 0, -0.55), "arm1": Vector3(2.8, 0, 0.55), "squash": Vector3(0.94, 1.1, 0.94)}],
			[1.0, {"body": Vector3(0.46, -0.25, 0), "head": Vector3(0.45, 0, 0), "arm0": Vector3(2.75, 0, -0.7), "arm1": Vector3(3.0, 0, 0.7), "squash": Vector3(0.92, 1.14, 0.92)}]],
		"strike": [[0.3, {"body": Vector3(-0.75, 0.15, 0), "head": Vector3(-0.2, 0, 0), "arm0": Vector3(1.1, 0, 0.2), "arm1": Vector3(0.9, 0, -0.2), "squash": Vector3(1.08, 0.88, 1.1), "root": Vector3(0, -0.06, -0.2)}],
			[0.7, {"body": Vector3(-0.6, 0.1, 0), "arm0": Vector3(0.7, 0, 0), "arm1": Vector3(0.6, 0, 0)}], [1.0, {}]],
		"stagger": [[0.25, {"body": Vector3(0.55, 0.4, 0.35), "head": Vector3(0.4, 0, 0.6), "arm0": Vector3(0.3, 0, -1.3), "arm1": Vector3(-0.4, 0, 1.1), "squash": Vector3(1.1, 0.85, 1.1)}],
			[1.0, {"body": Vector3(-0.3, 0, -0.15), "head": Vector3(-0.3, 0, 0.3), "arm0": Vector3(0.1, 0, -0.2), "squash": Vector3(1.04, 0.92, 1.04)}]],
		"stunned": [[0.08, {"body": Vector3(0.3, 0, 0.25), "arm0": Vector3(0.9, 0, -1.2), "arm1": Vector3(0.9, 0, 1.2)}],
			[0.2, {"body": Vector3(-0.55, 0.2, -0.2), "head": Vector3(-0.5, 0, 0.5), "squash": Vector3(1.14, 0.74, 1.14)}],
			[0.85, {"body": Vector3(-0.5, -0.2, 0.15), "head": Vector3(-0.45, 0, -0.4), "squash": Vector3(1.12, 0.76, 1.12)}], [1.0, {}]],
	},
	"listener": {
		"windup": [[1.0, {"body": Vector3(0.3, 0, 0), "head": Vector3(0.5, 0, 0.3), "arm0": Vector3(2.2, 0, -0.8), "arm1": Vector3(2.2, 0, 0.8), "squash": Vector3(0.94, 1.08, 0.94)}]],
		"strike": [[0.35, {"body": Vector3(-0.55, 0, 0), "head": Vector3(-0.3, 0, 0), "arm0": Vector3(1.2, 0, 0.5), "arm1": Vector3(1.2, 0, -0.5), "root": Vector3(0, 0, -0.2)}], [1.0, {}]],
		"stagger": [[0.3, {"body": Vector3(0.35, 0.3, 0.2)}], [1.0, {}]],
	},
	"knuckler": {
		"windup": [[1.0, {"squash": Vector3(1.3, 0.5, 1.3), "root": Vector3(0, -0.03, 0.12)}]],
		"strike": [[0.45, {"squash": Vector3(0.85, 1.35, 0.85), "root": Vector3(0, 0.75, 0)}], [1.0, {}]],
		"stagger": [[0.4, {"squash": Vector3(1.2, 0.6, 1.2)}], [1.0, {}]],
	},
}

func play(clip: String, duration := 0.5, hold := false) -> void:
	if not CLIPS.get(kind, {}).has(clip):
		return
	_clip = clip
	_clip_t = 0.0
	_clip_len = maxf(0.01, duration)
	_clip_hold = hold
	_from = _off.duplicate()

func stop() -> void:
	if _clip != "":
		play_out()
	stance = ""

func play_out() -> void:
	_clip_hold = false
	_clip_t = _clip_len

func playing_clip() -> String:
	return _clip

func _combat_pose(delta: float) -> void:
	var want := {}
	if _clip != "":
		_clip_t += delta
		var k := clampf(_clip_t / _clip_len, 0.0, 1.0)
		var frames: Array = CLIPS[kind][_clip]
		var a_t := 0.0
		var a: Dictionary = _from
		for f in frames:
			if k <= f[0]:
				var blend_w := smoothstep(0.0, 1.0, (k - a_t) / maxf(0.001, f[0] - a_t))
				var b: Dictionary = f[1]
				for joint in a.keys() + b.keys():
					var zero := Vector3.ONE if joint == "squash" else Vector3.ZERO
					want[joint] = (a.get(joint, zero) as Vector3).lerp(b.get(joint, zero), blend_w)
				break
			a_t = f[0]
			a = f[1]
			want = a.duplicate()
		if k >= 1.0 and not _clip_hold:
			_clip = ""
			want = {}
	elif stance == "guard" and kind == "morrow":
		want = {"arm_r": Vector3(1.3, 0, -0.6), "fore_r": Vector3(1.6, 0, -0.35), "arm_l": Vector3(1.15, 0, 0.5), "fore_l": Vector3(1.5, 0, 0.35), "torso": Vector3(0.06, 0, 0), "head": Vector3(-0.12, 0, 0), "root": Vector3(0, -0.05, 0)}
	# Ease out of poses that end or change outside a clip.
	var w := 1.0 if _clip != "" else minf(1.0, delta * 14.0)
	for joint in _off.keys() + want.keys():
		var zero := Vector3.ONE if joint == "squash" else Vector3.ZERO
		_off[joint] = (_off.get(joint, zero) as Vector3).lerp(want.get(joint, zero), w)
	var model: Node3D = get_child(0)
	model.position = _off.get("root", Vector3.ZERO)
	model.scale = _off.get("squash", Vector3.ONE)
	for joint in _off:
		if joint != "root" and joint != "squash" and parts.has(joint):
			parts[joint].rotation += _off[joint]

## Gesture poses: joint -> rotation offset (radians), blended in and out over the duration.
const GESTURES := {
	"explain": {"arm_r": Vector3(0.45, 0, 0.12), "fore_r": Vector3(1.05, 0, 0), "head": Vector3(0.05, 0.1, 0)},
	"both": {"arm_l": Vector3(0.35, 0, -0.22), "fore_l": Vector3(1.0, 0, 0), "arm_r": Vector3(0.35, 0, 0.22), "fore_r": Vector3(1.0, 0, 0)},
	"point": {"arm_r": Vector3(1.45, 0, 0.05), "fore_r": Vector3(0.1, 0, 0), "torso": Vector3(-0.05, -0.15, 0)},
	"shrug": {"arm_l": Vector3(0.1, 0, -0.35), "fore_l": Vector3(1.3, 0, -0.3), "arm_r": Vector3(0.1, 0, 0.35), "fore_r": Vector3(1.3, 0, 0.3), "head": Vector3(0, 0, 0.18)},
	"nod": {"head": Vector3(-0.3, 0, 0)},
	"shake": {"head": Vector3(0, 0.45, 0)},
	"chest": {"arm_r": Vector3(0.4, 0, -0.35), "fore_r": Vector3(1.9, 0, 0), "head": Vector3(-0.18, 0, 0)},
	"recoil": {"arm_l": Vector3(0.9, 0, -0.5), "arm_r": Vector3(0.9, 0, 0.5), "fore_l": Vector3(1.4, 0, 0), "fore_r": Vector3(1.4, 0, 0), "torso": Vector3(0.28, 0, 0), "head": Vector3(0.2, 0, 0)},
	"reach": {"arm_r": Vector3(1.25, 0, 0), "fore_r": Vector3(0.35, 0, 0), "torso": Vector3(-0.28, 0.1, 0)},
	"wave": {"arm_r": Vector3(2.5, 0, 0.35), "fore_r": Vector3(0.6, 0, 0)},
	"slump": {"torso": Vector3(-0.22, 0, 0), "head": Vector3(-0.42, 0, 0), "arm_l": Vector3(0.18, 0, 0), "arm_r": Vector3(0.18, 0, 0)},
	"think": {"arm_r": Vector3(0.55, 0, -0.3), "fore_r": Vector3(2.15, 0, 0), "head": Vector3(-0.08, -0.12, 0.14)},
	"fold": {"arm_l": Vector3(0.25, 0, 0.25), "fore_l": Vector3(1.55, 0.0, 0.55), "arm_r": Vector3(0.3, 0, -0.25), "fore_r": Vector3(1.45, 0, -0.55)},
}

func gesture(g: String, duration := 1.8) -> void:
	if not GESTURES.has(g):
		return
	_gesture = g
	_gesture_t = 0.0
	_gesture_len = duration

func is_person() -> bool:
	return kind == "morrow" or kind == "dot" or kind == "vale"

static func make(k: String) -> Node3D:
	var r = load("res://scripts/actors/Rig.gd").new()
	r.kind = k
	r.build()
	return r

func build() -> void:
	var model := Models.scene(kind)
	add_child(model)
	for n in model.find_children("*", "Node3D", true, false):
		parts[str(n.name)] = n
		_body_rest[str(n.name)] = n.transform
	if kind == "morrow":
		parts["tool"] = M.node(parts["hand_r"], Vector3(0, -0.05, -0.02))
	var owned: Array = ["arm0", "arm1", "body", "head"] if kind in ["ragpicker", "listener"] else []
	if kind == "morrow":
		owned = ["hips", "fore_l", "fore_r", "arm_l", "arm_r", "leg_l", "leg_r", "shin_l", "shin_r"]
	for n in owned:
		if parts.has(n):
			_reset_joints.append(n)
	if kind == "morrow":
		for k in ["arm_l", "arm_r"]:
			if parts.has(k):
				parts[k].rotation_degrees.z = -5.0 if k == "arm_l" else 5.0

func set_tool(t: String) -> void:
	var mount: Node3D = parts.get("tool")
	if mount == null:
		return
	for c in mount.get_children():
		c.queue_free()
	if t != "":
		Models.piece(mount, "tool_" + t)

func _process(delta: float) -> void:
	# Hidden rigs are not posed; far ones are posed a few times a second (visual only).
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) > 1600.0:
		_skipped += delta
		if _skipped < 0.1:
			return
		delta = _skipped
	_skipped = 0.0
	_t += delta
	_blink -= delta
	if parts.has("eye_l"):
		var open := 0.12 if _blink < 0.09 else 1.0
		parts["eye_l"].scale.y = open
		parts["eye_r"].scale.y = open
		if _blink <= 0.0:
			_blink = randf_range(1.8, 4.5)
	if parts.has("jaw") and kind == "morrow":
		parts["jaw"].rotation.x = -maxf(0.0, sin(_t * 17.0)) * 0.22 if talking else 0.0
	for n in _reset_joints:
		parts[n].rotation = _body_rest[n].basis.get_euler()
	_phase += delta * speed * 3.1
	var amp := clampf(speed / 3.0, 0.0, 1.4)
	_amp = amp
	var s := sin(_phase)
	match kind:
		"morrow":
			var hips: Node3D = parts["hips"]
			var breathe := sin(_t * 2.1) * 0.006 * (1.0 - minf(1.0, amp))
			hips.position.y = 0.86 - crouch * 0.27 + absf(cos(_phase)) * 0.04 * amp + breathe
			hips.rotation.y = s * 0.09 * amp
			hips.rotation.z = cos(_phase) * 0.035 * amp
			parts["torso"].rotation = Vector3(-crouch * 0.52 - amp * 0.09 - maxf(0.0, amp - 1.0) * 0.2 + breathe, -s * 0.15 * amp, 0)
			parts["leg_l"].rotation.x = s * 0.62 * amp + crouch * 0.95
			parts["leg_r"].rotation.x = -s * 0.62 * amp + crouch * 0.95
			parts["shin_l"].rotation.x = -maxf(0.0, -cos(_phase)) * 1.1 * amp - crouch * 1.6
			parts["shin_r"].rotation.x = -maxf(0.0, cos(_phase)) * 1.1 * amp - crouch * 1.6
			parts["arm_l"].rotation.x = -s * 0.55 * amp + crouch * 0.25
			parts["arm_r"].rotation.x = s * 0.4 * amp + crouch * 0.25
			parts["arm_l"].rotation.z = -0.09 - breathe
			parts["arm_r"].rotation.z = 0.09 + breathe
			parts["fore_l"].rotation.x = 0.18 + maxf(0.0, -s) * 0.6 * amp + crouch * 0.6
			parts["fore_r"].rotation.x = 0.22 + maxf(0.0, s) * 0.4 * amp + crouch * 0.6
			parts["head"].rotation = Vector3(crouch * 0.4 + sin(_t * 1.3) * 0.025 + amp * 0.05, sin(_t * 0.43) * 0.12 * (1.0 - minf(1.0, amp)) + s * 0.08 * amp, head_tilt + sin(_t * 0.7) * 0.035)
		"ragpicker":
			parts["body"].rotation = Vector3(sin(_phase * 0.5) * 0.08 * amp, 0, s * 0.1 * amp + sin(_t * 1.7) * 0.02)
			parts["head"].rotation.z = head_tilt
			if parts.has("arm0"):
				parts["arm0"].rotation += Vector3(s * 0.45 * amp + sin(_t * 1.3) * 0.04, 0, -0.04)
				parts["arm1"].rotation += Vector3(-s * 0.45 * amp + sin(_t * 1.1) * 0.04, 0, 0.04)
		"knuckler":
			for i in 6:
				var leg: Node3D = parts["leg%d" % i]
				leg.rotation.z = sin(_phase * 3.0 + i * 2.0) * 0.3 * minf(1.0, amp + 0.1)
		"listener":
			parts["body"].position.y = sin(_t * 1.4) * 0.05
			parts["head"].rotation.z = head_tilt + sin(_t * 0.9) * 0.08
			parts["arm0"].rotation.x = s * 0.3 * amp
			parts["arm1"].rotation.x = -s * 0.3 * amp
		"undertone":
			for i in 16:
				var lump: Node3D = parts["lump%d" % i]
				lump.scale = Vector3.ONE * (1.0 + 0.09 * sin(_t * 1.8 + i * 0.9))
			for i in 3:
				var face: Node3D = parts["face%d" % i]
				face.rotation = Vector3(sin(_t * 0.7 + i) * 0.12, sin(_t * 0.5 + i * 2.0) * 0.3, 0)
		"pip":
			parts["head"].rotation = Vector3(sin(_t * 6.0) * 0.05, sin(_t * 1.1) * 0.4, 0)
		"hand":
			for i in 4:
				parts["leg%d" % i].rotation.x = sin(_phase * 5.0 + i * 1.7) * 0.4 * minf(1.0, amp * 2.0)
		"dot", "vale":
			_person(s, amp, delta)
	if is_person():
		_express(delta)
	_combat_pose(delta)

## Walk, breathe and settle for Dot and Vale (jointed like Morrow).
func _person(s: float, amp: float, _delta: float) -> void:
	var breathe := sin(_t * 1.9) * 0.012
	var body: Node3D = parts["body"]
	var bob := absf(cos(_phase)) * 0.035 * amp
	body.position.y = bob
	body.rotation = Vector3(-amp * 0.07 + breathe * 0.3, -s * 0.08 * amp, 0)
	parts["head"].rotation = Vector3(sin(_t * 1.1) * 0.025 + (sin(_t * 5.3) * 0.035 if talking else 0.0), sin(_t * 0.37) * 0.08 * (1.0 - amp), head_tilt + sin(_t * 0.7) * 0.02)
	parts["head"].position.y = 1.665 + bob + breathe * 0.25
	if parts.has("leg_l"):
		parts["leg_l"].rotation.x = s * 0.5 * amp
		parts["leg_r"].rotation.x = -s * 0.5 * amp
		parts["shin_l"].rotation.x = -maxf(0.0, -cos(_phase)) * 0.95 * amp
		parts["shin_r"].rotation.x = -maxf(0.0, cos(_phase)) * 0.95 * amp
		parts["arm_l"].rotation = Vector3(-s * 0.4 * amp, 0, -0.06 - breathe)
		parts["arm_r"].rotation = Vector3(s * 0.4 * amp, 0, 0.06 + breathe)
		parts["fore_l"].rotation = Vector3(0.14 + maxf(0.0, -s) * 0.4 * amp, 0, 0)
		parts["fore_r"].rotation = Vector3(0.14 + maxf(0.0, s) * 0.4 * amp, 0, 0)

## Gestures, look-at, mouth and brows, layered over the base pose.
func _express(delta: float) -> void:
	if talking:
		_auto -= delta
		if _auto <= 0.0 and _gesture == "":
			_auto = randf_range(1.6, 3.2)
			gesture(["explain", "explain", "both", "nod", "shrug", "chest"].pick_random(), randf_range(1.3, 2.2))
	elif not still and _amp < 0.05:
		_fidget -= delta
		if _fidget <= 0.0 and _gesture == "":
			_fidget = randf_range(7.0, 14.0)
			gesture(["think", "shake", "nod"].pick_random(), 2.4)
	var torso: Node3D = parts.get("torso", parts.get("body"))
	if _gesture != "":
		_gesture_t += delta
		var k := _gesture_t / _gesture_len
		if k >= 1.0:
			_gesture = ""
		else:
			var w := smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.75, 1.0, k))
			var pose: Dictionary = GESTURES[_gesture]
			for joint in pose:
				var node: Node3D = torso if joint == "torso" else parts.get(joint)
				if node == null:
					continue
				var add: Vector3 = pose[joint]
				if _gesture == "shake":
					add.y *= sin(k * TAU * 3.0)
				elif _gesture == "nod":
					add.x *= absf(sin(k * PI * 3.0))
				elif _gesture == "wave" and joint == "fore_r":
					node.rotation.z += sin(_t * 9.0) * 0.45 * w
				node.rotation += add * w
	# Head (and a little chest) turns toward whatever has Morrow's or Dot's attention.
	var want := Vector2.ZERO
	if look_target != Vector3.INF and is_inside_tree():
		var local := to_local(look_target) - Vector3(0, 1.6, 0)
		if local.z < 0.6:
			want = Vector2(clampf(atan2(-local.x, -local.z), -1.0, 1.0), clampf(atan2(local.y, maxf(0.3, -local.z)), -0.5, 0.5))
	_look = _look.lerp(want, minf(1.0, delta * 4.0))
	var head: Node3D = parts["head"]
	head.rotation.y += _look.x * 0.75
	head.rotation.x += _look.y * 0.8
	torso.rotation.y += _look.x * 0.2
	var face := {"neutral": [0.0, 0.0], "angry": [-0.38, -0.004], "sad": [0.34, 0.0], "worried": [0.25, 0.004], "surprised": [0.05, 0.013], "happy": [0.08, 0.005]}
	var f: Array = face.get(mood, face["neutral"])
	for side in ["l", "r"]:
		var brow: Node3D = parts.get("brow_" + side)
		if brow == null:
			continue
		brow.rotation.z = lerp_angle(brow.rotation.z, float(f[0]) * (-1.0 if side == "l" else 1.0), minf(1.0, delta * 8.0))
		brow.position.y = lerpf(brow.position.y, _body_rest["brow_" + side].origin.y + float(f[1]), minf(1.0, delta * 8.0))
	if parts.has("jaw") and kind != "morrow":
		var open := maxf(0.0, sin(_t * 15.0)) * (0.6 + 0.4 * sin(_t * 5.0)) if talking else (0.5 if mood == "surprised" else 0.0)
		parts["jaw"].position.y = _body_rest["jaw"].origin.y - 0.011 * open
