extends Node
## Checks for the enjoyment pass: openings in combat, the dodge payoff, impact feedback,
## death hints, keepsake counts and the shift report.
##   godot --headless --fixed-fps 60 --path . res://tests/Enjoyment.tscn
const HALL := Vector3(33.0, 0, 19.0)     # open floor in Chapter 2 with clear sight lines
var main
var checks := 0
var fails := 0
var _died := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scripts/Main.gd").new()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	Game.died.connect(func(): _died = true)
	await frames(5)
	await openings()
	await noise_and_guard()
	await bots()
	await learning_and_rewards()
	print("%d checks, %d failures" % [checks, fails])
	Sfx.quit_game(1 if fails else 0)

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## A fresh Chapter 2 with a single ragpicker, alerted to Morrow, `gap` metres away.
func arena(diff: int, gap: float):
	Game.difficulty = diff
	main.start_chapter("ch2")
	await frames(3)
	if UI.directing():
		UI.director.skip_all()
	UI.flush_dialogue()
	main.level._spawn_rag()
	await frames(3)
	var p = main.level.player
	p.teleport(HALL, -PI / 2.0)
	p.yaw = -PI / 2.0
	p.rig.rotation.y = -PI / 2.0
	var e = null
	for x in main.level.enemies:
		if e == null and x.kind == "ragpicker":
			e = x
		else:
			x.disperse(9999.0)
	e.patrol = [HALL + Vector3(gap, 0, 0), HALL + Vector3(gap, 0, 0)]
	e.reset()
	e.rig.rotation.y = PI / 2.0
	await frames(2)
	e.state = "chase"
	e.awareness = 1.0
	e.goal = p.global_position
	e._timer = 6.0
	e._tele = 0.0
	Game.health = Game.max_health()
	return e

func openings() -> void:
	print("== openings")
	var e = await arena(1, 2.0)
	check(e.braced(), "an alerted ragpicker is braced")
	check(not e.hit() and e.state == "chase", "a plain blow on raised coats does not fold it (%s)" % e.state)
	check(Game.has("openings_taught"), "the first deflection teaches the rule")
	e._windup(main.level.player)
	check(not e.hit() and e.state == "windup", "a blow cannot cancel a swing already coming")
	e._tele = 0.5
	e.state = "chase"
	check(e.hit() and e.state == "stagger", "catching it as it notices him is an opening")
	check(e.hit() and e.state == "dispersed", "a staggered ragpicker falls to the second blow")
	e = await arena(1, 2.0)
	e.state = "patrol"
	check(e.hit() and e.state == "stagger", "an unaware ragpicker folds")
	e = await arena(1, 2.0)
	e.state = "recover"
	e._open = true
	check(e.hit() and e.state == "stagger", "a missed strike is an opening")
	e = await arena(0, 2.0)
	check(e.hit() and e.state == "stagger", "Story difficulty keeps the forgiving rule")
	# The close dodge.
	e = await arena(1, 1.2)
	var p = main.level.player
	e._windup(p)
	e.state = "strike"
	p._dodge_t = p.DODGE_TIME
	p._use_cd = 1.0
	e._land(p)
	check(e._overreach and p._use_cd == 0.0, "a close dodge overreaches it and readies the wrench")
	check(Game.health == Game.max_health(), "and costs nothing")
	# Contact feedback.
	e = await arena(1, 2.0)
	e.state = "patrol"
	var before: int = main.level.find_children("*", "CPUParticles3D", false, false).size()
	e.hit()
	check(main.level.find_children("*", "CPUParticles3D", false, false).size() > before, "a blow throws sparks")
	check(e._hitstop > 0.0, "a blow holds for a moment")
	await frames(20)
	check(e.rig.is_processing() and main.level.player.rig.is_processing(), "animation resumes after the hold")
	# The camera widens only when motion comfort allows it.
	check(is_equal_approx(main.level.player.FOV, 68.0), "base field of view unchanged")

func noise_and_guard() -> void:
	print("== noise and guard")
	var e = await arena(1, 4.0)
	var p = main.level.player
	Game.make_noise(p.global_position, 8.0)
	check(e.state == "chase", "his own swing or footfall does not break a chase (%s)" % e.state)
	Game.make_noise(p.global_position + Vector3(0, 0, 3.0), 16.0)
	check(e.state == "investigate", "a clatter elsewhere still lures it away (%s)" % e.state)
	# The second route: take the blow on the wrench, then answer it.
	e = await arena(1, 2.0)
	p = main.level.player
	p.yaw = -PI / 2.0
	Input.action_press("aim")
	var blocked := false
	for i in 400:
		await get_tree().physics_frame
		if e.state == "recover":
			blocked = true
			break
	Input.action_release("aim")
	await frames(3)
	check(blocked and Game.health == Game.max_health() and not e.braced(), "a blocked strike leaves it open (%s, hp %d)" % [e.state, Game.health])
	check(e.hit() and e.state == "stagger", "and the answer folds it")

## Plays one fight. `reads` = dodge the strike and hit only openings; otherwise swing on sight.
func fight(diff: int, reads: bool, gap: float) -> Array:
	var e = await arena(diff, gap)
	var p = main.level.player
	var dodging := false
	_died = false
	for i in 1500:
		UI.flush_dialogue()
		if _died:
			await frames(5)
			return [false, Game.max_health()]
		if e.state == "dispersed":
			break
		var to: Vector3 = e.global_position - p.global_position
		p.yaw = atan2(-to.x, -to.z)
		p.rig.rotation.y = p.yaw
		if reads and e.state == "strike" and e._phase_t <= 0.16 and not dodging:
			# Sidestep on the last beat.
			dodging = p.dodge(Vector3(0, 0, 1))
		if e.state == "windup":
			dodging = false
		var opening: bool = not reads or not e.braced()
		if opening and to.length() < 2.3 and p._use_cd <= 0 and p._hit_in < 0 and p._dodge_t <= 0 and p._stagger <= 0:
			p.swing_wrench()
		await get_tree().physics_frame
	return [e.state == "dispersed", Game.max_health() - Game.health]

func bots() -> void:
	print("== bots")
	for diff in [1, 2]:
		for reads in [false, true]:
			var wins := 0
			var lost := 0
			for t in 6:
				var r: Array = await fight(diff, reads, 6.0 + t * 0.15)
				wins += int(r[0])
				lost += r[1]
			print("BOT difficulty=%d %s: wins %d/6, health lost %d" % [diff, "reads telegraphs" if reads else "swings on sight", wins, lost])
			if reads:
				check(wins == 6 and lost <= 1, "reading the creature wins cleanly (difficulty %d)" % diff)
			else:
				check(lost >= 6, "swinging on sight is punished (difficulty %d)" % diff)

func learning_and_rewards() -> void:
	print("== learning and rewards")
	Game.new_game(1)
	Game.death_cause = "steam"
	check(Game.take_death_hint().begins_with("Scalded") and Game.take_death_hint() == "", "a death hint is given once")
	for cause in ["ragpicker", "knuckler", "listener", "lurker", "steam", "electric", "press", "fall", "sweep", "choir", "bell", "dark", "burst"]:
		check(Game.DEATH_HINTS.has(cause), "hint for " + cause)
	check(Game.district_keepsakes("ch1") == [0, 3], "keepsakes counted per district")
	Game.collectibles.append("ring")
	var report: String = Game.shift_report("ch1")
	check(report.contains("keepsakes 1/3") and report.contains("left undone") and report.contains("brass"), report)
	check(Game.shift_report("i1") == "", "set pieces file no report")
	Game.parts = 50
	check(Game.next_upgrade_text().contains("affordable"), "affordable upgrades are pointed out")
	Game.upgrades = Game.UPGRADES.keys()
	check(Game.next_upgrade_text() == "", "nothing left to buy says nothing")
	Game.new_game(1)
	main.start_chapter("ch1")
	await frames(3)
	UI.flush_dialogue()
	Game.set_flag("wing_ch1")
	main.next_level("ch2")
	check(main._report.begins_with("SHIFT REPORT"), "leaving a chapter queues its report")
	await frames(10)
