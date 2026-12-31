extends CharacterBody3D
## Creatures. One shared body for perception, memory, navigation and combat; the profile in STATS
## and a few per-kind rules decide which of those each creature actually has.
##   ragpicker  hunter: sees light, hears noise, searches where it last knew you to be
##   knuckler   swarm: short sight, pounces, held back by the lamp
##   listener   blind predator: hears only, cannot be harmed or blocked
##   lurker     stalker: lies as a heap of coats, rises behind you, cannot bear to be watched
## States: patrol, investigate, search, chase, windup, strike, recover, stagger, stunned,
##         lurk, retreat, dispersed. Only what a creature has perceived goes into `goal`.

const Rig := preload("res://scripts/actors/Rig.gd")
const Senses := preload("res://scripts/actors/ai/Senses.gd")
const Impact := preload("res://scripts/world/Impact.gd")
const Coats := preload("res://scripts/actors/Coats.gd")

## A close dodge through a strike leaves the creature off balance this much longer.
const OVERREACH := 1.6
const FLINCH := 0.3

const STATS := {
	"ragpicker": {"patrol": 0.85, "alert": 1.7, "chase": 2.3, "reach": 1.35, "damage": 1, "radius": 0.4, "height": 1.7,
		"windup": 0.65, "lunge": 0.55, "recover": 1.1},
	"knuckler": {"patrol": 1.3, "alert": 2.0, "chase": 2.5, "reach": 1.7, "damage": 1, "radius": 0.2, "height": 0.4,
		"windup": 0.45, "lunge": 1.5, "recover": 0.9},
	"listener": {"patrol": 1.1, "alert": 2.2, "chase": 2.6, "reach": 1.4, "damage": 2, "radius": 0.45, "height": 2.6,
		"windup": 0.85, "lunge": 0.4, "recover": 1.4},
	"lurker": {"patrol": 0.0, "alert": 1.8, "chase": 2.7, "reach": 1.3, "damage": 1, "radius": 0.36, "height": 1.5,
		"windup": 0.55, "lunge": 0.6, "recover": 1.2},
}
const HUNTING := ["chase", "windup", "strike", "recover"]
const HEAP := Vector3(1.2, 0.24, 1.2)

var level
var kind := "ragpicker"
var patrol: Array = []
var safe_point := Vector3.INF
var state := "patrol"
var rig: Node3D
var goal := Vector3.ZERO     # last place it has reason to believe Morrow is
var heading := Vector3.ZERO  # which way he was going when it last knew
var awareness := 0.0         # 0..1, how sure it is that it has seen Morrow
var _index := 0
var _timer := 0.0            # memory left before it gives up
var _tele := 0.0             # reaction pause before it moves
var _attack_cd := 0.0
var _cue := 1.0
var _path: Array = []
var _repath := 0.0
var _wait := 0.0
var _phase_t := 0.0          # time left in windup / strike / recover / stagger / stunned
var _strike_dir := Vector3.FORWARD
var _struck := false
var _search: Array = []
var _look_t := 0.0
var _stuck_t := 0.0
var _stuck_n := 0
var _last_pos := Vector3.ZERO
var _sidestep := 0.0
var _side_dir := Vector3.ZERO
var _aim := Vector3.INF      # the target progress is being measured against
var _best := INF
var _no_gain := 0.0
var _lit := 0.0
var _soak := 0.0
var _cone: SpotLight3D
var _wary_t := 0.0             # after being driven off, awareness decays slower for a while
var _call_cd := 0.0            # knucklers: pause between rallying calls
var _locker_goal := Vector3.INF  # a locker it watched Morrow climb into
var _open := true            # false once a strike has landed: it recovers with its guard up
var _overreach := false      # Morrow slipped the strike at the last moment
var _flinch := 0.0
var _hitstop := 0.0
var coats: Node3D            # ragpickers only: shows whether a blow would fold it
var _coats_said := 0.0
var _deflections := 0        # blows swallowed in a row

func _ready() -> void:
	collision_layer = 8
	collision_mask = 3
	var s: Dictionary = STATS[kind]
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = s["radius"]
	cap.height = maxf(s["height"], s["radius"] * 2.0)
	shape.shape = cap
	shape.position.y = cap.height / 2.0
	add_child(shape)
	rig = Rig.make("ragpicker" if kind == "lurker" else kind)
	add_child(rig)
	if kind == "ragpicker":
		coats = Coats.new()
		rig.parts.get("body", rig).add_child(coats)
	if kind == "ragpicker" or kind == "knuckler":
		# A faint beam shows where its eyes are pointing.
		_cone = SpotLight3D.new()
		_cone.spot_angle = 34.0
		_cone.spot_range = 8.0 if kind == "ragpicker" else 5.0
		_cone.light_energy = 1.3
		_cone.light_volumetric_fog_energy = 5.0
		_cone.position = Vector3(0, 1.55 if kind == "ragpicker" else 0.3, -0.2)
		_cone.rotation.x = -0.22
		rig.add_child(_cone)
	if kind == "lurker":
		_become_heap()
	_last_pos = position
	Game.noise_made.connect(_on_noise)

func _mult() -> float:
	return [0.75, 1.0, 1.2][Game.difficulty]

func _by_difficulty(v: Array) -> float:
	return v[Game.difficulty]

## True while it is actively after Morrow (drives the threat mood and blocks hiding/saving).
func hunting() -> bool:
	return state in HUNTING

func _set_state(s: String) -> void:
	state = s
	if s in ["patrol", "lurk"]:
		rig.head_tilt = 0.0
		rig.stop()

## Keeps the coats matching the combat rule, and says so when it changes mid-fight.
func _process(delta: float) -> void:
	if coats == null:
		return
	_coats_said = maxf(0.0, _coats_said - delta)
	var up := braced()
	if up == coats.raised:
		return
	coats.raised = up
	if level == null or level.player == null or state == "dispersed" or global_position.distance_to(level.player.global_position) > 14.0:
		return
	Sfx.play_at(level, global_position + Vector3.UP, "creak" if up else "scuff", 2.0 if up else 6.0, 18.0)
	if _coats_said <= 0.0 and state != "windup":
		_coats_said = 4.0
		UI.caption("its coats close up" if up else "its coats hang open")

# ------------------------------------------------------------------ hearing
func _on_noise(p: Vector3, radius: float) -> void:
	if state in ["stagger", "stunned", "dispersed", "lurk", "retreat"] or state in ["windup", "strike"] or level.player == null:
		return
	if kind == "lurker" or (kind == "knuckler" and radius < 8.0):
		return
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	# The Listener ignores footsteps unless they are really close or running.
	if kind == "listener" and radius < 8.0 and d > 1.6:
		return
	if level.near_station(p) or not Senses.hears(level, global_position, p, radius):
		return
	# Noise Morrow makes right where he is (a swing, a footfall) tells a creature that is already
	# fighting him nothing new. Before this, his own wrench broke its chase and restarted its
	# reaction pause. Noises made elsewhere (cans, bells, steam) still lure it away.
	if kind != "listener" and state in ["chase", "recover"] and p.distance_to(level.player.global_position) < 1.5:
		goal = p
		return
	if state != "investigate" and state != "chase":
		_tele = _by_difficulty([1.6, 0.9, 0.55])
		rig.head_tilt = 0.45
		UI.caption({"ragpicker": "a ragpicker tilts its head", "knuckler": "clicking pauses", "listener": "the Listener turns toward the sound"}[kind])
	heading = (p - goal).normalized() if goal != Vector3.ZERO and p.distance_to(goal) < 6.0 else Vector3.ZERO
	state = "investigate"
	goal = p
	_search = []
	_repath = 0.0
	_timer = 20.0 if kind == "listener" and radius >= 16.0 else 15.0

## Morrow climbed into a hiding locker while this creature was watching. It remembers where.
func saw_hide(p: Vector3, vel := Vector3.ZERO) -> void:
	if kind != "ragpicker" or state in ["stagger", "stunned", "dispersed", "lurk", "retreat", "windup", "strike"]:
		return
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	var watched: bool = hunting() or awareness > 0.25 or d < 6.0
	if not watched or not _los(p):
		return
	_locker_goal = p
	goal = p
	heading = vel * Vector3(1, 0, 1)
	_search = []
	_path = []
	_repath = 0.0
	_timer = 20.0
	_wary_t = 20.0
	if state != "investigate":
		_tele = _by_difficulty([1.2, 0.7, 0.4])
	state = "investigate"
	rig.head_tilt = 0.45
	UI.caption("it saw the locker door move - it comes to check")
	Sfx.play_at(level, global_position + Vector3.UP, "drag", 3.0, 16.0)

## A knuckler that has found Morrow clicks for the others. They converge on its last known
## place, not on wherever he has run to since.
func _call_others() -> void:
	if kind != "knuckler" or _call_cd > 0.0 or level == null:
		return
	_call_cd = 8.0
	var rallied := false
	for e in level.enemies:
		if e == self or e.kind != "knuckler" or e.hunting():
			continue
		if e.state in ["dispersed", "stagger", "stunned", "lurk", "retreat"]:
			continue
		if e.global_position.distance_to(global_position) > 13.0:
			continue
		e.goal = goal
		e.heading = heading
		e._search = []
		e._path = []
		e._repath = 0.0
		e._timer = maxf(e._timer, 12.0)
		e.state = "investigate"
		rallied = true
	if rallied:
		UI.caption("clicking answers clicking, from across the room")

# ------------------------------------------------------------------ damage
## A wrench blow. Returns false when it cannot be harmed.
func hit() -> bool:
	if state == "dispersed":
		return false
	if kind == "listener":
		UI.toast("The wrench passes straight through.")
		return false
	if braced():
		_deflect()
		return false
	_deflections = 0
	Sfx.play("hit", -2.0)
	Sfx.play("clank", -12.0, 1.35)
	UI.hud.hit_marker = 0.25
	_impact(true)
	if kind == "knuckler":
		disperse(30.0)
		_burst_apart()
	elif state == "lurk":
		disperse(60.0)
		_burst_apart()
		UI.caption("the heap bursts into loose coats")
	elif state == "stagger" or state == "stunned":
		disperse(45.0)
		_burst_apart()
		UI.caption("the ragpicker falls apart, for now")
		Game.make_noise(global_position, 10.0)
	else:
		UI.caption("the blow folds it back")
		_shove(0.35)
		stagger(5.0)
		Sfx.play_at(level, global_position + Vector3.UP, "groan", 2.0, 16.0)
	return true

## An alerted ragpicker has its coats up and takes a blow without folding. It has to be caught
## unaware, or just as it notices Morrow, or after a strike that missed, was blocked or parried,
## or while something else has it helpless. Story difficulty keeps the old forgiving rule.
func braced() -> bool:
	if kind != "ragpicker" or Game.difficulty == 0:
		return false
	match state:
		"chase":
			return _tele <= 0.0
		"windup", "strike":
			return true
		"recover":
			return not _open
	return false

func _deflect() -> void:
	Sfx.play("clank", -2.0, 0.62)
	_impact(false)
	UI.caption("the coats swallow the blow")
	# A swing already coming cannot be stopped this way: that is the moment to dodge or guard.
	if state == "chase":
		_flinch = FLINCH
		_shove(0.55)
		rig.play("stagger", FLINCH)
	_deflections += 1
	if _deflections % 3 == 0:
		UI.toast("Not while the coats are up. Wait for them to drop.")
	if not Game.has("openings_taught"):
		Game.set_flag("openings_taught")
		UI.toast(Loc.translate("Its coats are up. Make an opening: [%s] clear as it strikes, or guard with [%s] - then hit.") % [Settings.key_label("dodge"), Settings.key_label("aim")], 6.0)

func _impact(strong: bool) -> void:
	var toward: Vector3 = Vector3.ZERO
	if level.player:
		toward = ((level.player.global_position - global_position) * Vector3(1, 0, 1)).normalized()
		level.player.impact(strong)
	var height: float = 1.1 if kind == "ragpicker" else 0.35
	Impact.sparks(level, global_position + Vector3(0, height, 0) + toward * 0.35, strong)
	_hitstop = 0.09 if strong else 0.05
	rig.set_process(false)

func _burst_apart() -> void:
	Impact.scraps(level, global_position + Vector3(0, 0.9 if kind == "ragpicker" else 0.3, 0))
	Sfx.play_at(level, global_position + Vector3.UP, "bones", 2.0, 16.0)

## Knocked back along the line of the blow, never through walls.
func _shove(distance: float) -> void:
	if level.player == null:
		return
	var away: Vector3 = (global_position - level.player.global_position) * Vector3(1, 0, 1)
	move_and_collide(away.normalized() * distance)

func stagger(seconds: float) -> void:
	state = "stagger"
	_phase_t = seconds
	_timer = seconds
	rig.head_tilt = -0.8
	rig.play("stagger", 0.6)

## Knocked senseless by the environment (steam, live water, a hard current).
func stun(seconds: float, why := "") -> void:
	if state in ["stunned", "dispersed"] or kind == "listener":
		return
	if state == "lurk":
		_rise()
	state = "stunned"
	_phase_t = seconds
	rig.head_tilt = -0.8
	rig.play("stunned", seconds)
	Sfx.play_at(level, global_position + Vector3.UP, "groan", 4.0, 18.0)
	if why != "":
		UI.caption(why)

func disperse(seconds: float) -> void:
	state = "dispersed"
	_timer = seconds
	visible = false
	collision_layer = 0

func push(v: Vector3) -> void:
	if kind == "listener" or state in ["dispersed", "lurk"]:
		return
	move_and_collide(v)
	_soak += v.length()
	# A ragpicker held in the jet long enough is waterlogged and helpless.
	if _soak > 3.2 and state != "stunned":
		_soak = 0.0
		stun(5.0, "the jet knocks it flat, waterlogged")
	elif not state in ["stagger", "stunned"]:
		stagger(1.0)

func reset() -> void:
	_hitstop = 0.0
	_flinch = 0.0
	rig.set_process(true)
	_set_state("lurk" if kind == "lurker" else "patrol")
	awareness = 0.0
	position = patrol[0]
	_index = 0
	_path = []
	_search = []
	if kind == "lurker":
		_become_heap()

# ------------------------------------------------------------------ sight
func _los(p: Vector3) -> bool:
	return not Senses.blocked(level, global_position, p)

func _can_see(player, d: float) -> bool:
	if player.mode == "hidden" or state in ["stagger", "stunned"]:
		return false
	var pp: Vector3 = player.global_position
	if kind == "ragpicker":
		var to := (pp - global_position).normalized()
		var front := (-rig.global_transform.basis.z).dot(to) > 0.45
		var seen: bool = (d < 2.4 and not player.crouching) or (player.lamp_on and d < 9.0 and front) or (d < 5.0 and front and not player.crouching)
		return seen and _los(pp)
	if kind == "knuckler":
		return d < 7.0 and _los(pp)
	return false

func _lamp_on_me(player, reach: float) -> bool:
	if not player.lamp_on:
		return false
	var to: Vector3 = global_position - player.global_position
	to.y = 0
	return to.length() < reach and player.facing().dot(to.normalized()) > 0.86 and _los(player.global_position)

# ------------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	_attack_cd -= delta
	_wary_t -= delta
	_call_cd -= delta
	_soak = maxf(0.0, _soak - delta * 0.6)
	var player = level.player
	if player == null:
		return
	if _hitstop > 0.0:
		_hitstop -= delta
		if _hitstop <= 0.0:
			rig.set_process(true)
		return
	if state == "dispersed":
		_timer -= delta
		if _timer <= 0:
			visible = true
			collision_layer = 8
			reset()
		return
	if UI.directing():
		rig.speed = 0.0
		return
	var pp: Vector3 = player.global_position
	var d := Vector2(pp.x - global_position.x, pp.z - global_position.z).length()
	var safe: bool = level.near_station(pp)
	var s: Dictionary = STATS[kind]
	_cues(delta, d)
	_hazards()

	if state in ["stagger", "stunned"]:
		_phase_t -= delta
		rig.speed = 0.0
		if _phase_t <= 0:
			# It comes round angry, and looks where it last knew you were.
			rig.stop()
			rig.head_tilt = 0.0
			_attack_cd = 0.8
			state = "patrol"
		return
	if _flinch > 0.0 and state == "chase":
		_flinch -= delta
		rig.speed = 0.0
		return
	if state == "lurk":
		_lurk(player, d)
		return
	if state == "retreat":
		_retreat(delta, player)
		return
	if state in ["windup", "strike", "recover"]:
		_combat(delta, player, d, s, safe)
		return

	# ---- perception
	var seen := not safe and _can_see(player, d)
	if seen:
		var rate := clampf(1.9 - d * 0.17, 0.45, 1.8) * (0.55 if player.crouching else 1.0) * (1.4 if player.lamp_on else 1.0) * _mult()
		awareness = 1.0 if state == "chase" or d < 1.8 else minf(1.0, awareness + rate * delta)
		if awareness >= 1.0:
			if state != "chase":
				_tele = _by_difficulty([1.4, 0.8, 0.5])
				rig.head_tilt = 0.45
				UI.caption("it has seen you" if kind == "ragpicker" else "the clicking turns frantic")
			state = "chase"
			heading = player.velocity * Vector3(1, 0, 1)
			goal = pp
			_search = []
			_timer = 3.0
			_call_others()
		elif awareness > 0.4:
			state = "investigate"
			goal = pp
			_timer = maxf(_timer, 6.0)
	else:
		awareness = maxf(0.0, awareness - delta * (0.16 if _wary_t > 0.0 else 0.45))
	if player.mode == "hidden" and state == "chase":
		state = "investigate"
		_timer = 6.0
		_wary_t = 14.0
	# A lurker never loses a Morrow who turns his back; it has no other sense.
	if kind == "lurker":
		if _lamp_on_me(player, 10.0):
			_lit += delta
			if _lit > 1.6:
				_lit = 0.0
				state = "retreat"
				_phase_t = 2.2
				rig.play("stagger", 0.5)
				UI.caption("it cannot bear to be watched")
				Sfx.play_at(level, global_position + Vector3.UP, "drag", 4.0, 18.0)
			rig.speed = 0.0
			return
		_lit = maxf(0.0, _lit - delta)
		if not safe and player.mode != "hidden" and d < 14.0:
			state = "chase"
			goal = pp
			_timer = 4.0
		elif state == "chase":
			state = "retreat"
			_phase_t = 2.0
			return
	if _cone:
		_cone.light_color = Color("ff3a20") if state == "chase" else (Color("ffb030") if state in ["investigate", "search"] or awareness > 0.0 else Color("58d8c8"))

	var held := kind == "knuckler" and _lamp_on_me(player, 8.0)

	# ---- decide where to walk
	var speed := 0.0
	match state:
		"patrol":
			goal = patrol[_index]
			speed = s["patrol"]
			if Vector2(goal.x - position.x, goal.z - position.z).length() < 0.5:
				_index = (_index + 1) % patrol.size()
				_wait = 1.2
				_path = []
		"investigate":
			speed = s["alert"]
			_timer -= delta
			if _timer <= 0:
				_set_state("patrol")
			elif Vector2(goal.x - position.x, goal.z - position.z).length() < 0.8 and _tele <= 0:
				_begin_search()
		"search":
			speed = s["alert"] * 0.8
			_timer -= delta
			if _look_t > 0:
				# Stand and sweep its head from side to side.
				_look_t -= delta
				speed = 0.0
				rig.rotation.y += sin(_look_t * 4.0) * delta * 2.2
			elif _search.is_empty() or _timer <= 0:
				_set_state("patrol")
			elif Vector2(_search[0].x - position.x, _search[0].z - position.z).length() < 0.6:
				_search.pop_front()
				_look_t = 1.4
				_path = []
		"chase":
			speed = s["chase"]
			if not seen and kind != "lurker":
				_timer -= delta
				if _timer <= 0:
					state = "investigate"
					_timer = 15.0
					_wary_t = 16.0
	_wait -= delta
	if _tele > 0:
		_tele -= delta
		speed = 0.0
		if _tele <= 0:
			rig.head_tilt = 0.0
	if _wait > 0 and state == "patrol":
		speed = 0.0
	speed *= _mult()

	# ---- attack
	if state != "patrol" and d < s["reach"] and _attack_cd <= 0 and not held and not safe and _tele <= 0 and player.mode != "hidden" and _los(pp):
		_windup(player)
		return

	var dir := Vector3.ZERO
	var target: Vector3 = _search[0] if state == "search" and not _search.is_empty() else goal
	if held:
		dir = global_position - pp
		dir.y = 0
		dir = dir.normalized()
		speed = 1.4
	elif speed > 0:
		dir = _steer(delta, target)
		if dir == Vector3.ZERO:
			speed = 0.0
	velocity = Vector3(dir.x * speed, 0, dir.z * speed)
	move_and_slide()
	position.y = 0.0
	rig.speed = speed
	var face := dir if dir != Vector3.ZERO else (goal - global_position)
	if held:
		face = pp - global_position
	if _look_t <= 0 and face.length() > 0.2:
		_turn(face, delta * 6.0)

func _turn(face: Vector3, w: float) -> void:
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-face.x, -face.z), minf(1.0, w))

# ------------------------------------------------------------------ navigation
func _steer(delta: float, target: Vector3) -> Vector3:
	# Side-stepping counts as movement, so also insist on actually getting closer.
	if _aim.distance_to(target) > 1.0:
		_aim = target
		_best = INF
		_no_gain = 0.0
	var left := Vector2(target.x - position.x, target.z - position.z).length()
	if left < _best - 0.4:
		_best = left
		_no_gain = 0.0
	else:
		_no_gain += delta
		if _no_gain > 6.0:
			_no_gain = 0.0
			_give_up()
			return Vector3.ZERO
	# Recovery: if it has been trying to walk and barely moved, step sideways; give up if that fails.
	_stuck_t += delta
	if _stuck_t > 0.8:
		if position.distance_to(_last_pos) < 0.18:
			_stuck_n += 1
			var to := (target - global_position) * Vector3(1, 0, 1)
			_side_dir = to.normalized().rotated(Vector3.UP, PI / 2.0 * (1.0 if _stuck_n % 2 else -1.0))
			_sidestep = 0.45
			_path = []
			if _stuck_n >= 4:
				_give_up()
		else:
			_stuck_n = 0
		_stuck_t = 0.0
		_last_pos = position
	if _sidestep > 0:
		_sidestep -= delta
		return _side_dir
	_repath -= delta
	if _repath <= 0 or _path.is_empty():
		_repath = 0.45
		_path = level.find_path(global_position, target)
		if _path.size() > 1:
			_path.pop_front()
	while _path.size() > 1 and Vector2(_path[0].x - position.x, _path[0].z - position.z).length() < 0.35:
		_path.pop_front()
	var step: Vector3 = _path[0] if _path.size() > 1 else target
	var dir := step - global_position
	dir.y = 0
	return Vector3.ZERO if dir.length() < 0.3 else dir.normalized()

func _give_up() -> void:
	_stuck_n = 0
	_search = []
	if state == "patrol":
		_index = (_index + 1) % patrol.size()
	elif kind != "lurker":
		_set_state("patrol")

## It reached where it thought you were. Look there, then where you were probably heading.
func _begin_search() -> void:
	state = "search"
	_look_t = 1.4
	_search = []
	var guesses := [goal + heading.normalized() * 3.0 if heading.length() > 0.2 else Vector3.INF,
		goal + Vector3(3.0, 0, 0), goal + Vector3(0, 0, -3.0), goal + Vector3(-2.0, 0, 2.0)]
	if _locker_goal != Vector3.INF:
		guesses.insert(0, _locker_goal)
		_locker_goal = Vector3.INF
	for g in guesses:
		if g != Vector3.INF and level.walkable(level.to_cell(g)) and _search.size() < 3:
			_search.append(g)
	UI.caption("it is searching")

# ------------------------------------------------------------------ combat
func _windup(player) -> void:
	state = "windup"
	_phase_t = STATS[kind]["windup"] * _by_difficulty([1.35, 1.0, 0.85])
	_struck = false
	_open = true
	_overreach = false
	rig.play("windup", _phase_t, true)
	rig.head_tilt = 0.3
	rig.speed = 0.0
	Sfx.play_at(level, global_position + Vector3.UP, {"knuckler": "clicks", "listener": "whisper"}.get(kind, "groan"), 6.0, 20.0)
	if not Game.has("combat_reminded"):
		# Guard/dodge are taught in the prologue but first needed much later; re-teach once, here.
		Game.set_flag("combat_reminded")
		if kind == "listener":
			UI.toast(Loc.translate("It draws breath — [%s] clear of the line. A guard won't stop it.") % [Settings.key_label("dodge")], 4.5)
		else:
			UI.toast(Loc.translate("It rears back — [%s] sideways, or hold [%s] to guard.") % [Settings.key_label("dodge"), Settings.key_label("aim")], 4.5)
	else:
		UI.caption({"knuckler": "clicking stops - it crouches", "listener": "every voice draws breath"}.get(kind, "coats heave up to strike"))
	_turn(player.global_position - global_position, 1.0)

func _combat(delta: float, player, d: float, s: Dictionary, safe: bool) -> void:
	_phase_t -= delta
	rig.speed = 0.0
	var to: Vector3 = player.global_position - global_position
	to.y = 0
	match state:
		"windup":
			# It tracks you for the first part of the wind-up, then commits. That is the dodge window.
			if _phase_t > s["windup"] * 0.35:
				_turn(to, delta * 8.0)
			_strike_dir = -rig.global_transform.basis.z
			if _phase_t <= 0:
				state = "strike"
				_phase_t = 0.22
				rig.play("strike", 0.45)
		"strike":
			velocity = _strike_dir * (float(s["lunge"]) / 0.22) * clampf(d - 0.55, 0.0, 1.0)
			move_and_slide()
			position.y = 0.0
			if not _struck and _phase_t <= 0.12:
				_struck = true
				var in_front := to.length() < 0.7 or _strike_dir.dot(to.normalized()) > 0.45
				if not safe and player.mode != "hidden" and to.length() < float(s["reach"]) * 0.95 and in_front and _los(player.global_position):
					_land(player)
			if state == "strike" and _phase_t <= 0:
				state = "recover"
				_phase_t = s["recover"] * (OVERREACH if _overreach else 1.0)
				if _cone and _open:
					_cone.light_color = Color("e8f4ff")   # eyes wash out: it is open
		"recover":
			if _phase_t <= 0:
				rig.head_tilt = 0.0
				_attack_cd = 0.9
				goal = player.global_position if _los(player.global_position) and player.mode != "hidden" else goal
				state = "chase" if kind != "listener" else "investigate"
				_timer = 6.0

func _land(player) -> void:
	Game.death_cause = kind
	var result: String = player.receive_attack(STATS[kind]["damage"], global_position, kind == "listener")
	match result:
		"parried":
			stagger(2.8)
			return
		"blocked":
			state = "recover"
			_phase_t = 1.5
			rig.play("stagger", 0.5)
			return
		"dodged":
			_overreach = true
			if level.player:
				level.player.ready_counter()
			UI.caption("it overreaches - now")
			return
		"immune":
			_open = false
			return
	_open = false
	_attack_cd = 3.0
	if player.mode == "hand":
		player.exit_hand()
	if kind == "listener":
		if safe_point != Vector3.INF:
			level.main.fade_blink()
			player.teleport(safe_point)
		UI.toast("The Listener throws Morrow clear.")
		_set_state("patrol")
		position = patrol[0]
		_index = 0
		_path = []
		_attack_cd = 5.0

# ------------------------------------------------------------------ environment
func _hazards() -> void:
	if state in ["stunned", "dispersed"] or kind == "listener":
		return
	match level.hazard_for(global_position):
		"steam":
			stun(4.5, "the steam scalds it rigid")
		"electric":
			stun(6.0, "live water: it locks and spasms")

# ------------------------------------------------------------------ stalker
func _become_heap() -> void:
	rig.scale = HEAP
	collision_layer = 0
	state = "lurk"

func _lurk(player, d: float) -> void:
	rig.speed = 0.0
	# A slow swell: the only tell that this pile of coats is breathing.
	rig.scale = HEAP * Vector3(1.0, 1.0 + 0.09 * sin(Time.get_ticks_msec() / 520.0), 1.0)
	if player.mode == "hidden" or level.near_station(player.global_position) or d > 5.0 or _attack_cd > 0:
		return
	var to: Vector3 = global_position - player.global_position
	to.y = 0
	var watched: bool = player.aim_dir().dot(to.normalized()) > 0.35
	if (not watched or d < 1.3) and _los(player.global_position):
		_rise()

func _rise() -> void:
	collision_layer = 8
	state = "chase"
	_tele = _by_difficulty([1.4, 1.0, 0.7])
	_timer = 4.0
	_lit = 0.0
	var tw := create_tween()
	tw.tween_property(rig, "scale", Vector3.ONE, _tele).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at(level, global_position + Vector3.UP, "drag", 8.0, 20.0)
	UI.caption("behind you, wet cloth stands up")

func _retreat(delta: float, player) -> void:
	_phase_t -= delta
	var away: Vector3 = global_position - player.global_position
	away.y = 0
	velocity = away.normalized() * 3.2
	move_and_slide()
	position.y = 0.0
	rig.speed = 3.2
	_turn(away, delta * 8.0)
	if _phase_t <= 0:
		# Slip to whichever hiding place is farthest from Morrow, out of the way.
		var best: Vector3 = patrol[0]
		for p in patrol:
			if p.distance_to(player.global_position) > best.distance_to(player.global_position):
				best = p
		position = best
		_attack_cd = 6.0
		_become_heap()

func _cues(delta: float, d: float) -> void:
	_cue -= delta
	if _cue > 0 or state == "lurk":
		return
	_cue = 3.5 if state == "patrol" else 2.0
	if d < 13.0:
		var snd: String = {"knuckler": "clicks", "listener": "whisper"}.get(kind, "drag")
		Sfx.play_at(level, global_position + Vector3.UP, snd, 2.0, 18.0)
		UI.caption({"knuckler": "ceramic clicking", "listener": "many voices, very close"}.get(kind, "wet fabric dragging"))
