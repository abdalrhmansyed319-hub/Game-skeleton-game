extends RefCounted
## Directed story scenes, played by ui/Director.gd inside the live level.

const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")
const BOOTH := Vector3(-60, 0, -60)

static func _head(n: Node3D) -> Vector3:
	return n.global_position + Vector3(0, 1.5, 0)

## A point in front of / beside a character, in their own frame (they face -Z).
static func _by(rig_owner: Node3D, offset: Vector3) -> Vector3:
	return rig_owner.global_transform * offset

## Dot's dispatch desk on the surface: a small set the camera cuts away to.
static func booth(level) -> Node3D:
	if level.has_meta("booth"):
		return level.get_meta("booth")
	var root := M.node(level, BOOTH)
	var wall := M.surface("plank", Color("4a3320"), Color("38261a"), 0.5, {"grime": 0.5})
	M.box(root, Vector3(5.0, 3.4, 0.2), wall, Vector3(0, 1.7, 1.1))
	M.box(root, Vector3(0.2, 3.4, 4.0), wall, Vector3(-2.5, 1.7, -0.8))
	M.box(root, Vector3(0.2, 3.4, 4.0), wall, Vector3(2.5, 1.7, -0.8))
	M.box(root, Vector3(5.0, 0.2, 4.4), M.surface("plank", Color("2e2218"), Color("241a12"), 0.5), Vector3(0, -0.1, -0.8))
	Models.piece(root, "desk", Vector3(0, -0.12, -0.55), 0.0, Vector3(1.2, 0.92, 0.9))
	# Street map with the drains marked, the radio and a lamp.
	M.box(root, Vector3(2.0, 1.2, 0.04), M.flat(Color("c9b98c"), 0.8), Vector3(-0.7, 2.05, 0.98))
	for i in 9:
		M.box(root, Vector3(0.9 if i % 2 == 0 else 0.03, 0.025 if i % 2 == 0 else 0.7, 0.01), M.flat(Color("2a6f68"), 0.5, 0.0, 0.3), Vector3(-1.45 + i * 0.19, 1.65 + fmod(i * 0.37, 0.8), 0.955))
	for i in 3:
		Models.piece(root, "frame", Vector3(0.9 + i * 0.55, 2.2 + (i % 2) * 0.15, 0.98), PI, Vector3.ONE * 0.6)
	M.box(root, Vector3(0.45, 0.26, 0.24), M.flat(Color("23392f"), 0.4, 0.5), Vector3(0.55, 1.03, -0.6))
	M.ball(root, 0.035, M.flat(Color("7dff9a"), 0.2, 0.0, 4.0), Vector3(0.43, 1.07, -0.73))
	M.cyl(root, 0.006, 0.4, M.flat(Color("9aa0a5"), 0.3, 0.9), Vector3(0.72, 1.33, -0.6))
	M.cyl(root, 0.15, 0.13, M.flat(Color("1f4d44"), 0.35, 0.6), Vector3(-0.75, 1.4, -0.5), Vector3(0, 0, 18), 0.05)
	var key := OmniLight3D.new()
	key.light_color = Color("ffcf8a")
	key.light_energy = 1.7
	key.omni_range = 4.0
	key.position = Vector3(-0.75, 1.55, -0.9)
	key.shadow_enabled = true
	root.add_child(key)
	var rim := OmniLight3D.new()
	rim.light_color = Color("8ab4ff")
	rim.light_energy = 0.7
	rim.omni_range = 3.5
	rim.position = Vector3(1.6, 2.3, 0.2)
	root.add_child(rim)
	var dot_rig: Node3D = load("res://scripts/actors/Rig.gd").make("dot")
	dot_rig.position = Vector3(0, 0, 0.1)
	root.add_child(dot_rig)
	root.set_meta("dot", dot_rig)
	level.set_meta("booth", root)
	return root

## Shot of Dot at her desk.
static func dot(level, text: String, gesture := "explain", mood := "neutral", tight := false) -> Dictionary:
	var b := booth(level)
	var rig: Node3D = b.get_meta("dot")
	var from := BOOTH + (Vector3(0.35, 1.68, -1.35) if tight else Vector3(-0.7, 1.75, -2.1))
	return {"cam": from, "cam_to": from + Vector3(0.12, -0.02, 0.18), "look": BOOTH + Vector3(0, 1.52, 0.1), "fov": 40.0 if tight else 46.0,
		"speaker": "Dot", "text": text, "act": [[rig, gesture, mood, from]]}

## Close on Morrow from the front quarter.
static func morrow(level, text: String, gesture := "explain", mood := "neutral", side := 1.0, speaker := "Morrow") -> Dictionary:
	var p = level.player
	var from := _by(p.rig, Vector3(0.75 * side, 1.55, -1.9))
	return {"cam": from, "cam_to": _by(p.rig, Vector3(0.55 * side, 1.52, -1.7)), "look": _by(p.rig, Vector3(0, 1.35, 0)), "fov": 42.0,
		"speaker": speaker, "text": text, "act": [[p.rig, gesture, mood]]}

## Establishing move from behind Morrow into the space he is facing.
static func reveal(level, text: String, time := 5.5, speaker := "") -> Dictionary:
	var p = level.player.rig
	return {"cam": _by(p, Vector3(1.4, 1.5, 2.4)), "cam_to": _by(p, Vector3(0.5, 3.2, 0.6)), "look": _by(p, Vector3(0, 1.3, -5.0)),
		"look_to": _by(p, Vector3(0, 0.9, -11.0)), "fov": 62.0, "time": time, "text": text, "speaker": speaker}

static func intro(level) -> Array:
	var p = level.player
	match level.id:
		"prologue":
			var at: Vector3 = p.global_position
			return [
				{"cam": at + Vector3(-4.0, 2.7, 4.6), "cam_to": at + Vector3(-2.4, 2.1, 3.0), "look": at + Vector3(1.5, 1.0, -0.5), "fov": 60.0, "time": 5.0,
					"text": "Brindlewick Sanitation. Maintenance depot. 11:40 at night, on festival night."},
				morrow(level, "Morrow looks at his hand. One finger is missing.", "think", "worried", 1.0, ""),
				morrow(level, "Right. There you are. In the lunchbox. Good start to the shift.", "shrug", "happy", -1.0),
				dot(level, "Night shift, this is dispatch. Morrow - are all your pieces present?", "explain"),
				morrow(level, "Most of them. Define 'present'.", "shrug"),
				dot(level, "Hard hat, wrench, work order. And please try not to lose anything important. Again.", "point", "worried", true),
				{"cam": at + Vector3(1.0, 2.2, 3.0), "cam_to": at + Vector3(0.0, 2.0, 0.4), "look": at + Vector3(-2.0, 1.2, -4.0), "fov": 55.0, "time": 3.5,
					"text": "Locker 7 first."},
			]
		"ch1":
			return [
				{"cam": Vector3(15.0, 0.65, 17.6), "cam_to": Vector3(22.0, 1.1, 17.0), "look": Vector3(30.0, 0.0, 17.0), "fov": 62.0, "time": 5.5,
					"text": "Lantern Junction. Every drain in the old quarter ends up here."},
				dot(level, "Service Tunnels. Pump 3 is past the junction, south-east. The station's by the ladder if you need it.", "point"),
				morrow(level, "Right. That pipe is screaming. I'll mark it urgent.", "point", "worried"),
			]
		"ch2":
			return [
				{"cam": Vector3(42.5, 3.5, 22.0), "cam_to": Vector3(43.0, 2.4, 14.0), "look": Vector3(55.0, 1.2, 8.0), "look_to": Vector3(58.0, 1.4, 14.0), "fov": 64.0, "time": 6.0,
					"text": "The Floodworks. Built to keep the city dry. Somewhere along the way it was taught to do something else."},
				dot(level, "You can see the lift from there. It stays dead until three turbines say otherwise.", "explain"),
				morrow(level, "Three turbines, one channel. Classic.", "shrug"),
			]
		"ch3":
			return [
				reveal(level, "Streets under the streets. Shop signs still behind their glass. Nobody upstairs remembers the address."),
				dot(level, "Old City Drains. There's a tram tunnel to the Quiet Plant, past the signal box.", "point"),
				morrow(level, "Somebody bricked up a whole high street and didn't mention it.", "both", "surprised"),
				dot(level, "...Somebody might not have been able to.", "think", "sad", true),
			]
		"ch4":
			return [
				reveal(level, "White tile. Glass tanks. Turquoise liquid moving through clear tubes, very quietly."),
				dot(level, "The Quiet Plant. There's an orientation terminal in the next room. You should hear it from them before you hear it from me.", "chest", "sad"),
				morrow(level, "'From me'? Dot. What did you do here?", "think", "worried"),
				dot(level, "Night crew. A long time ago. Read the terminal, Morrow.", "slump", "sad", true),
			]
		"ch5":
			return [
				reveal(level, "Checkerboard walkways over black water. Doors standing alone in the air."),
				reveal(level, "Something tall paces the hub ahead.", 4.0),
				morrow(level, "Dot? ...No signal. All right. Visible walkway, readable map, one job at a time.", "nod", "worried"),
			]
		"ch6":
			var vale_rig: Node3D = level.get("_vale")
			var dee := _find(level, "dot")
			var out: Array = [
				{"cam": Vector3(23.0, 4.5, 26.0), "cam_to": Vector3(22.0, 2.0, 15.0), "look": Vector3(24.0, 2.0, 0.0), "look_to": Vector3(24.0, 6.0, 0.0), "fov": 64.0, "time": 6.0,
					"text": "The reservoir. The Undertone stands round the control platform, made of everything the city would not keep."},
				{"cam": vale_rig.global_position + Vector3(2.4, 1.5, 2.2), "cam_to": vale_rig.global_position + Vector3(1.6, 1.2, 1.6), "look": vale_rig.global_position + Vector3(0, 0.7, 0), "fov": 45.0,
					"speaker": "Vale", "text": "Don't. Leave me under it. I've given it reasons enough.", "act": [[vale_rig, "slump", "sad"]]},
				{"cam": Vector3(18.0, 1.0, 12.0), "cam_to": Vector3(19.0, 2.0, 10.0), "look": Vector3(24.0, 3.0, 0.0), "fov": 50.0, "speaker": "Undertone", "text": "He would end us."},
				morrow(level, "He's also under a beam. First things first.", "point", "angry"),
			]
			if dee:
				out.append({"cam": _by(dee, Vector3(0.6, 1.6, -1.8)), "look": _head(dee), "fov": 42.0, "speaker": "Dot",
					"text": "I came down seventy-one stairs. Tell me there's a plan.", "act": [[dee, "both", "worried", p]]})
				out.append(morrow(level, "There's a wrench.", "shrug", "happy", -1.0))
			return out
	return []

static func _find(level, kind: String) -> Node3D:
	for c in level.get_children():
		if c.has_method("gesture") and c.kind == kind:
			return c
	return null

## Chapter 1: the pump starts and something under the water gives way.
static func pump_restart(level) -> Array:
	var pump: Vector3 = level.pos("panel")
	var thing: Array = [null]
	return [
		{"cam": pump + Vector3(-4.0, 1.9, 0.5), "cam_to": pump + Vector3(-2.6, 1.5, 0.3), "look": pump + Vector3(0, 0.9, 0), "fov": 50.0, "time": 3.0,
			"text": "The pump roars, the right way round this time.", "do": func(): level.surge(2.5)},
		{"cam": pump + Vector3(-9.0, 2.4, -1.0), "cam_to": pump + Vector3(-7.5, 1.8, 0.0), "look": pump + Vector3(-4.0, 0.2, 3.5), "fov": 55.0, "time": 4.0,
			"text": "Something tall beneath the water folds up, and sinks.",
			"do": func():
				if level.water_fx and level.water_fx.is_inside_tree():
					var at: Vector3 = pump + Vector3(-4.0, -0.4, 3.5)
					thing[0] = level.npc("listener", at, PI * 0.3)
					var tw: Tween = thing[0].create_tween()
					tw.tween_property(thing[0], "position:y", -3.2, 3.2).set_trans(Tween.TRANS_SINE)
					tw.tween_callback(thing[0].queue_free)
					for i in 4:
						tw.parallel().tween_callback(func(): level.water_fx.splash(Vector3(at.x, level.WATER_Y, at.z), 1.6)).set_delay(i * 0.6)},
		{"cam": Vector3(31.0, 2.4, 17.0), "cam_to": Vector3(33.5, 1.8, 17.0), "look": Vector3(37.0, 1.3, 17.0), "fov": 55.0, "time": 3.2,
			"text": "A pressure surge bursts the Floodworks gate.", "do": func(): Sfx.play("gate", 6.0)},
		dot(level, "That gauge just - Morrow, that's the flood gate. NEW PRIORITY: CONTAIN FLOODING.", "both", "surprised", true),
		morrow(level, "A little leak becomes a big leak. A big leak becomes a meeting.", "shrug", "worried"),
	]

## Chapter 4: Vale, behind glass.
static func vale(level) -> Array:
	var v: Node3D = level.get("_vale")
	var p = level.player
	var to: Vector3 = v.global_position - p.global_position
	p.rig.rotation.y = atan2(-to.x, -to.z)
	var vh := _head(v)
	var over := _by(p.rig, Vector3(1.05, 1.95, 1.9))
	var glow := OmniLight3D.new()
	glow.light_color = Color("d8ecff")
	glow.light_energy = 1.6
	glow.omni_range = 4.0
	level.add_child(glow)
	glow.global_position = v.global_position + Vector3(0.8, 2.6, -1.0)
	var face := v.global_position + Vector3(0.5, 1.6, -1.25)
	return [
		{"through": true, "cam": over, "cam_to": over.lerp(vh, 0.3), "look": vh, "fov": 36.0, "speaker": "Vale", "text": "Mr. Bell. You look well, considering.", "act": [[v, "explain", "neutral", p]]},
		morrow(level, "You know my name. That makes one of us who's sure of it.", "think", "worried"),
		{"cam": face, "cam_to": face + Vector3(-0.15, 0, 0.15), "look": vh, "fov": 38.0, "speaker": "Vale", "text": "At midnight the fireworks go up. Nobody will hear the Separator being destroyed.", "act": [[v, "think", "neutral"]]},
		{"cam": v.global_position + Vector3(-1.6, 1.3, -2.2), "look": vh, "fov": 40.0, "speaker": "Vale", "text": "A city cannot live inside its worst day forever.", "act": [[v, "fold", "sad"]]},
		morrow(level, "Maybe not. But someone ought to get a say.", "chest", "angry", -1.0),
		{"through": true, "cam": over.lerp(vh, 0.35), "cam_to": over.lerp(vh, 0.15), "look": vh, "fov": 46.0, "time": 4.5,
			"text": "Behind the glass, Vale turns a key. The control room locks him out of reach, and the purge begins.",
			"act": [[v, "reach", "angry"], [p.rig, "recoil", "surprised"]], "do": func(): Sfx.play("clank", 4.0, 0.7)},
	]

## Chapter 6: everyone has their say before the choice.
static func final_talk(level) -> Array:
	var v: Node3D = level.get("_vale")
	var p = level.player
	p.rig.rotation.y = 0.0
	return [
		{"cam": p.global_position + Vector3(3.0, 1.1, 2.5), "cam_to": p.global_position + Vector3(2.2, 2.2, 3.2), "look": Vector3(24.0, 3.0, 0.0), "fov": 60.0,
			"speaker": "Undertone", "text": "We kept what they threw away. Their weddings. Their children. Their worst day."},
		{"cam": v.global_position + Vector3(1.2, 1.6, 1.6), "look": _head(v), "fov": 40.0, "speaker": "Vale",
			"text": "I gave them quiet. I would have told you I'd do it again. I find I can't quite finish the sentence.", "act": [[v, "chest", "sad", p]]},
		dot(level, "Whatever you choose, Morrow, I'll sign the form. This time I'll read it first.", "chest", "sad", true),
		morrow(level, "Then let's decide what we keep.", "nod", "neutral"),
	]

## Staged last moments before the epilogue cards.
static func ending(level, which: String) -> Array:
	if level == null or level.player == null or level.id != "ch6":
		return []
	var p = level.player
	p.rig.rotation.y = 0.0
	var big: Node3D = level.get("_big")
	var wide := {"cam": p.global_position + Vector3(4.0, 3.0, 8.0), "cam_to": p.global_position + Vector3(1.5, 5.0, 12.0), "look": Vector3(23.0, 2.0, 2.0), "fov": 62.0, "time": 7.0}
	var fade := func(scale: float, secs: float):
		if big and big.is_inside_tree():
			var tw := big.create_tween().set_parallel()
			tw.tween_property(big, "scale", Vector3.ONE * scale, secs).set_trans(Tween.TRANS_SINE)
			tw.tween_property(big, "position:y", -2.0 - (3.6 - scale) * 2.0, secs)
	match which:
		"return":
			wide.merge({"text": "Morrow opens the first sluice a quarter turn. Light climbs the pipes toward the sleeping city.",
				"do": func():
					Sfx.play("surge", 2.0)
					fade.call(1.1, 7.0)
					var l := OmniLight3D.new()
					l.light_color = Color("7ffff0")
					l.omni_range = 40.0
					l.light_energy = 0.0
					level.add_child(l)
					l.global_position = Vector3(24, 5, 6)
					l.create_tween().tween_property(l, "light_energy", 5.0, 6.0)})
			return [morrow(level, "Slowly, then. Nobody gets drowned in their own life.", "reach", "sad"), wide]
		"preserve":
			wide.merge({"text": "The Undertone draws itself together, smaller, and waits to be asked.", "do": func(): fade.call(2.2, 6.0)})
			return [morrow(level, "You keep it. They ask. You answer. One voice at a time.", "explain", "happy"), wide]
		_:
			wide.merge({"text": "The water goes still. Then it goes grey.",
				"do": func():
					fade.call(0.05, 6.0)
					for n in level.lamps:
						n.create_tween().tween_property(n.get_meta("light"), "light_energy", 0.15, 6.0)})
			return [morrow(level, "...I'm sorry.", "slump", "sad"), wide]
