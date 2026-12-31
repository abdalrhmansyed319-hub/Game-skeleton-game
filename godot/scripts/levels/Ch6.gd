extends "res://scripts/world/Level.gd"
const Scenes := preload("res://scripts/levels/Scenes.gd")
const RelayRules := preload("res://scripts/levels/RelayRules.gd")
## Extra seconds between sweeps once the relay carries a true signal.
const CALM := 3.0
## What We Keep: rescue Vale, stabilise the reservoir, choose.

var _vale: Node3D
var _beam: Node3D
var _brace: Node3D
var _big: Node3D
var _sweep: MeshInstance3D
var _sweep_t := 6.0
var _sweep_rect := Rect2()
var _sweep_warn := false
var _sweep_axis := 0
var _relay := {"state": RelayRules.START.duplicate(), "wrong": 0}

func build() -> void:
	style["ceiling"] = false
	style["ambient"] = Color(0.34, 0.48, 0.5)
	style["ambient_energy"] = 1.2
	style["lamp"] = Color("c4ecd4")
	style["fog"] = Color(0.0, 0.06, 0.07)
	init_grid(24, 19, "_")
	room(9, 14, 6, 4)              # approach
	room(3, 3, 18, 11)             # control platform
	mark("start", 11, 16)
	mark("station", 14, 16)
	mark("dot", 9, 15)
	mark("vale", 5, 6)
	mark("brace", 4, 9)
	mark("lift", 9, 5)
	mark("pressure", 19, 5)
	mark("steam", 18, 5)
	mark("relay", 19, 11)
	mark("crack1", 8, 12)
	mark("crack2", 10, 12)
	mark("barrier", 4, 12)
	mark("console", 12, 3)
	mark("pip", 12, 15)
	bake()
	for p in [Vector2i(4, 4), Vector2i(12, 4), Vector2i(19, 4), Vector2i(4, 12), Vector2i(12, 9), Vector2i(19, 12), Vector2i(12, 16)]:
		var w := to_world(p, 3.6)
		lamp(w, 2.2, null, p.y != 9)
		M.cyl(self, 0.015, 24.0, M.flat(Color("111111"), 0.5), w + Vector3(0, 12.2, 0))
	station("station")
	_big = npc("undertone", Vector3(24.0, -2.0, 0.0), PI)
	_big.scale = Vector3.ONE * 3.6
	# Lit from the water below so it towers over the platform.
	for side in [-1.0, 1.0]:
		var up := SpotLight3D.new()
		up.light_color = Color("46e8d0") if side < 0.0 else Color("9a8cff")
		up.light_energy = 9.0
		up.spot_range = 22.0
		up.spot_angle = 38.0
		up.light_volumetric_fog_energy = 3.0
		add_child(up)
		up.global_position = Vector3(24.0 + side * 7.0, -1.5, 8.0)
		up.look_at(Vector3(24.0, 6.0, 0.0))
	lamp(Vector3(24.0, 6.0, 4.0), 2.4, Color("3fe0c8"), false, 20.0)

	var dot := npc("dot", pos("dot"), -0.6)
	interact("dot", dot.position, "Talk to Dot", func():
		UI.say([["Dot", "I came down the service stairs. Seventy-one of them. You owe me a knee."], ["Morrow", "I have spares."], ["Dot", "Whatever you choose up there, it's yours. I've made enough choices for you."]]))

	var vp := pos("vale")
	_vale = npc("vale", vp, 1.2)
	_beam = M.node(self, vp + Vector3(0, 0.5, 0))
	Models.piece(_beam, "beam").rotation_degrees = Vector3(0, 30, 8)
	_brace = M.node(self, pos("brace"))
	Models.piece(_brace, "brace", Vector3.ZERO, 0.0, Vector3(1.0, 0.72, 1.0))
	interact("brace", pos("brace"), "Release the brace (wrench)", func():
		Sfx.play("clank", 3.0)
		stage("brace"),
		{"hold": 1.2, "cond": func(): return not Game.has("brace")})
	var lp := pos("lift")
	lever("lift", lp, "Activate the lift", func():
		Sfx.play("gate")
		stage("beam_up")
		UI.toast("The lift takes the weight of the beam."), {"cond": func(): return Game.has("brace") and not Game.has("beam_up")})
	interact("vale", vp + Vector3(1.2, 0, 0), "Pull Vale clear", func():
		stage("vale_safe")
		UI.say([["Vale", "Why? I'd have erased it. I'd have erased you."], ["Morrow", "I don't leave people under beams. It's in the handbook. Page one."], ["Vale", "...The pressure release, the signal relay, the dry barrier. It will sweep the platform. Watch for the light."]]),
		{"hold": 1.0, "cond": func(): return Game.has("beam_up") and not Game.has("vale_safe")})

	# Phase 2 devices.
	var live := func(): return Game.has("vale_safe")
	steam("steam", 0.0)
	steams.back()["off_flag"] = "pressure"
	valve("pressure", "pressure", "PRESSURE RELEASE\ntime it between jets", func():
		stage("pressure")
		UI.toast(Loc.translate("Pressure released. (%d/3)") % _count()), func(): return Game.has("vale_safe") and not Game.has("pressure"))
	var rp := pos("relay")
	Models.piece(self, "cabinet", rp + Vector3(0.6, 0, 0), PI / 2.0, Vector3(1.3, 0.75, 1.0))
	sign_at(rp + Vector3(0, 2.2, 0), "SIGNAL RELAY", Color("ffc52f"), 34)
	_collider(world_body, rp + Vector3(0.6, 0.7, 0), Vector3(0.5, 1.4, 1.2))
	interact("relay", rp + Vector3(-0.3, 0, 0), "Tune the signal relay", func():
		UI.menus.relay_panel(_relay, _relay_done),
		{"cond": func(): return Game.has("vale_safe") and not Game.has("relay")})
	for i in 2:
		var cp := pos("crack%d" % (i + 1), 0.6)
		M.box(self, Vector3(1.0, 1.4, 0.3), M.flat(Color("594a2c"), 0.3, 0.8), cp + Vector3(0, 0.1, 0.55))
		crack("barrier_crack%d" % (i + 1), cp + Vector3(0, 0, 0.35), "CRACK %d" % (i + 1), Callable(), live)
	lever("barrier", pos("barrier"), "Raise the dry barrier", func():
		if Game.has("barrier_crack1") and Game.has("barrier_crack2"):
			stage("barrier")
			UI.toast(Loc.translate("Dry barrier up. (%d/3)") % _count())
		else:
			Sfx.play("wrong")
			UI.toast("The barrier won't hold until both cracks are sealed."), {"cond": func(): return Game.has("vale_safe") and not Game.has("barrier")})

	var con := pos("console")
	for i in 3:
		Models.piece(self, "console", con + Vector3(-1.2 + i * 1.2, 0, -0.6), PI, Vector3(0.9, 0.85, 1.0))
	for i in 3:
		M.box(self, Vector3(0.6, 0.08, 0.4), M.flat([Color("3fe0c8"), Color("ffc52f"), Color("c7352b")][i], 0.2, 0.0, 2.0), con + Vector3(-0.9 + i * 0.9, 1.14, -0.55))
	_collider(world_body, con + Vector3(0, 0.6, -0.6), Vector3(3.0, 1.2, 0.8))
	interact("console", con + Vector3(0, 0, 0.3), "Make the final decision", _choose,
		{"radius": 2.2, "cond": func(): return _count() == 3})

	_sweep = M.box(self, Vector3(1, 0.04, 1), M.flat(Color(0.12, 0.75, 0.7, 0.24), 0.2, 0.0, 0.35), Vector3.ZERO)
	_sweep.visible = false
	pip_spot(pos("pip"))

func _relay_done() -> void:
	stage("relay")
	UI.toast(Loc.translate("Signal matched. (%d/3)") % _count())
	UI.caption("the relay steadies: the sweep slows")
	_sweep_t = sweep_pause()
	_sweep_warn = false
	_sweep.visible = false
	UI.say([["", "The carrier catches. Under the hiss, very far off, thousands of people are humming the same song - in tune."], ["Dot", "That is the municipal signal. That is us."]])

## Seconds between a surge and the next warning.
func sweep_pause() -> float:
	return (6.5 if Game.difficulty < 2 else 5.0) + (CALM if Game.has("relay") else 0.0)

func _count() -> int:
	return int(Game.has("pressure")) + int(Game.has("relay")) + int(Game.has("barrier"))

func _choose() -> void:
	main.checkpoint()
	Game.save_to("final")
	Sfx.mood("")
	if not Game.has("final_talk"):
		Game.set_flag("final_talk")
		UI.director.play(self, Scenes.final_talk(self), _choose)
		return
	UI.choice("What do we keep?", "The reservoir is stable. The Undertone waits. A checkpoint has been saved; you can return to this moment after the credits.", [
		["RETURN THE MEMORIES\nReleased to the city in a controlled wave. People will remember what they lost, with the grief and the anger.", func(): _confirm("return", "Return the memories")],
		["PRESERVE THE UNDERTONE\nSealed and safe, with a voice. Memories stay until their owners ask. The city must maintain it.", func(): _confirm("preserve", "Preserve the Undertone")],
		["PURGE THE RESERVOIR\nThe memories and the Undertone are destroyed. The city stays stable. Nothing can be recovered.", func(): _confirm("purge", "Purge the reservoir")],
		["Not yet", Callable()],
	], 900)

func _confirm(which: String, label: String) -> void:
	UI.choice(label + "?", "This is the end of the shift.", [
		["Yes. " + label + ".", func(): main.end_game(which)],
		["Go back", _choose],
	])

func refresh() -> void:
	_brace.visible = not Game.has("brace")
	if Game.has("beam_up"):
		_beam.position.y = 2.4
	if Game.has("vale_safe"):
		_vale.position = pos("dot") + Vector3(10.0, 0, 0)
		_vale.rotation.y = 0.4
	if not Game.has("brace"):
		objective("Vale is trapped. Release the brace with the wrench.", "brace")
	elif not Game.has("beam_up"):
		objective("Activate the lift.", "lift")
	elif not Game.has("vale_safe"):
		objective("Pull Vale clear.", "vale")
	elif _count() < 3:
		var t := "pressure" if not Game.has("pressure") else ("relay" if not Game.has("relay") else "crack1")
		objective(Loc.translate("Stabilise the reservoir in any order — Pressure, Signal, Barrier: %d/3 done.") % _count(), t)
	else:
		objective("Go to the console.", "console")

func _physics_process(delta: float) -> void:
	super(delta)
	_big.position.y = -2.0 + sin(Time.get_ticks_msec() * 0.0012) * 0.35
	if not Game.has("vale_safe") or _count() == 3 or player == null:
		_sweep.visible = false
		_sweep_warn = false
		_sweep_t = 6.0
		return
	_sweep_t -= delta
	if _sweep_t > 0:
		if _sweep_warn:
			_sweep.transparency = 0.5 * absf(sin(_sweep_t * 8.0))
		return
	if not _sweep_warn:
		_sweep_warn = true
		_sweep_t = 4.5 if Game.difficulty == 0 else 3.0
		var c := to_cell(player.global_position)
		_sweep_axis = (_sweep_axis + 1) % 2
		if _sweep_axis == 0:
			_sweep_rect = Rect2(6.0, clampi(c.y, 3, 12) * CELL, 36.0, CELL * 2.0)
		else:
			_sweep_rect = Rect2(clampi(c.x, 3, 19) * CELL, 6.0, CELL * 2.0, 22.0)
		_sweep.position = Vector3(_sweep_rect.get_center().x, 0.06, _sweep_rect.get_center().y)
		_sweep.scale = Vector3(_sweep_rect.size.x, 1.0, _sweep_rect.size.y)
		_sweep.visible = true
		Sfx.play("whisper", 3.0)
		UI.caption("the Undertone draws breath: leave the bright line")
	else:
		_sweep_warn = false
		_sweep.visible = false
		_sweep_t = sweep_pause()
		Sfx.play("surge", 3.0)
		var p: Vector3 = player.global_position
		if _sweep_rect.has_point(Vector2(p.x, p.z)) and not near_station(p):
			Game.death_cause = "sweep"
			player.hurt(1, p + Vector3(0, 0, -1))

func intro() -> void:
	UI.say([["", "The Undertone surrounds the control platform. Vale is trapped beneath a fallen beam."], ["Undertone", "He would end us."], ["Morrow", "He's also under a beam. First things first."]])
