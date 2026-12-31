extends "res://scripts/world/Level.gd"
## Surface maintenance depot: walk, equip, read, test the lamp, open the hatch.

var _hatch_lid: Node3D
var _lid_wheel: Node3D
var _shutter: Node3D

func build() -> void:
	style["ambient_energy"] = 0.6
	start_yaw = -PI / 2.0
	init_grid(19, 14)
	room(1, 1, 7, 6)      # lobby
	room(9, 1, 9, 6)      # office
	room(8, 4, 1, 2)
	room(3, 7, 2, 2)      # passage to storage
	room(1, 9, 6, 4)      # dark storage
	room(14, 7, 2, 1)     # shutter
	room(11, 8, 7, 5)     # hatch room
	mark("start", 3, 3)
	mark("station", 1, 4)
	mark("locker", 2, 1)
	mark("order", 13, 1)
	mark("job", 17, 4)
	mark("portrait", 5, 1)
	mark("banner", 11, 1)
	mark("shelf", 1, 10)
	mark("shelf2", 6, 12)
	mark("lunch", 6, 6)
	mark("crown", 1, 12)
	mark("badge", 17, 1)
	mark("tape", 6, 9)
	mark("hatch", 14, 11)
	bake()

	lamp(Vector3(8.0, 3.4, 8.0), 2.4, null, true)
	lamp(Vector3(27.0, 3.4, 8.0), 2.4, null, true)
	lamp(Vector3(8.0, 2.8, 15.0), 0.7)
	lamp(Vector3(29.0, 3.4, 21.0), 1.8, null, true)
	station("station")

	# Locker with the hard hat and wrench.
	var locker := prop("locker", 0.6)
	Models.piece(locker, "locker")
	solid(locker, Vector3(1.4, 2.2, 0.55), Vector3(0, 1.1, 0))
	sign_at(locker.position + Vector3(0, 2.5, 0), "M. - LOCKER 7", Color("ddd9c9"), 28)
	interact("locker", locker.position + Vector3(0, 0, 0.7), "Take the hard hat and wrench", _take_gear, {"cond": func(): return not Game.has("has_hat")})

	var desk := prop("order", 0.5)
	Models.piece(desk, "desk")
	interact("order", desk.position + Vector3(0, 0, 0.9), "Read the work order", _read_order, {"cond": func(): return not Game.has("read_order")})

	var portrait := prop("portrait", 0.92)
	Models.piece(portrait, "frame", Vector3(0, 1.8, 0.05))
	interact("portrait", portrait.position + Vector3(0, 0, 0.6), "Look at the portrait", func():
		UI.say([["", "'DOT WREN - DISPATCHER OF THE YEAR.' Eleven years running."], ["Morrow", "She votes for herself. I've seen the ballot."]]))

	var banner := pos("banner")
	sign_at(Vector3(banner.x, 3.2, 2.15), "NIGHT OF CLEAR WATERS\nLeave yesterday behind!", Color("3fe0c8"), 52, false)
	for i in 3:
		M.box(self, Vector3(0.9, 1.3, 0.05), M.flat(Color("6d93b8"), 0.1, 0.0, 0.55), Vector3(21.0 + i * 4.0, 2.2, 2.03))

	for s in ["shelf", "shelf2"]:
		var shelf := prop(s, 0.65)
		Models.piece(shelf, "shelf")
		solid(shelf, Vector3(1.6, 2.0, 0.6), Vector3(0, 1.0, 0))

	collectible("lunch_tin", "lunch")
	collectible("crown", "crown")
	collectible("badge", "badge")
	tape("tape")
	job("depot_light", "job", "Replace the broken depot light", func():
		lamp(Vector3(33.0, 3.2, 9.0), 1.8)
		UI.say([["Morrow", "New bulb. The depot may now be disappointed in itself with full visibility."]]))
	if "depot_light" in Game.jobs:
		lamp(Vector3(33.0, 3.2, 9.0), 1.8)

	_shutter = gate("shutter", [Vector2i(14, 7), Vector2i(15, 7)], "metal")

	var h := pos("hatch")
	Models.piece(self, "hatch_ring", h)
	_hatch_lid = M.node(self, h + Vector3(0, 0.08, 0))
	Models.piece(_hatch_lid, "hatch_lid")
	_lid_wheel = M.node(_hatch_lid, Vector3(0, 0.14, 0))
	M.ring(_lid_wheel, 0.2, 0.27, M.flat(Color("c7352b"), 0.35, 0.5))
	M.box(_lid_wheel, Vector3(0.45, 0.04, 0.04), M.flat(Color("c7352b"), 0.35, 0.5))
	sign_at(h + Vector3(0, 1.9, 0), "SEWER ACCESS", Color("ffc52f"), 34)
	interact("hatch", h, "Crank the sewer hatch open (wrench)", func():
		Sfx.play("gate")
		Game.make_noise(h, 9.0)
		stage("hatch_open")
		UI.say([["Dot", "That's you through. Pump 3, Lantern Junction, and report anything unusual."], ["Morrow", "The water is bright turquoise."], ["Dot", "...Unusually?"], ["Morrow", "'Unusual' is doing a lot of work tonight."]]),
		{"hold": 1.0, "cond": func(): return not Game.has("hatch_open") and Game.has("lamp_tested") and Game.has("read_order")})
	interact("descend", h, "Climb down into the Service Tunnels", func():
		main.next_level("ch1"), {"cond": func(): return Game.has("hatch_open")})

	trigger(Vector3(8.0, 0, 22.0), 3.2, func():
		stage("lamp_tested")
		UI.say([["Morrow", "Lamp works. It has found: a dark room. Outstanding."]]),
		"", func(): return Game.has("has_hat") and player.lamp_on and not Game.has("lamp_tested"))

func _take_gear() -> void:
	Game.flags["has_hat"] = true
	Game.give_tool("wrench")
	player.update_hat()
	Sfx.play("pickup")
	UI.say([["", "Hard hat equipped. Pipe wrench equipped."], ["Morrow", "Hat on. Skull officially protected from the skull up."],
		["", "Press [%s] to toggle the helmet lamp." % Settings.key_label("lamp")],
		["", "Mouse or right stick looks around; [%s] opens your journal." % Settings.key_label("journal")],
		["", "If something comes at him: hold [%s] to guard with the wrench, [%s] to dodge. A ragpicker that means trouble pulls its coats up and swallows a blow: strike while they hang open. Running is usually better." % [Settings.key_label("aim"), Settings.key_label("dodge")]]])
	stage("has_hat", false)

func _read_order() -> void:
	UI.choice("WORK ORDER - NIGHT SHIFT", "1.  Inspect Pump 3.\n2.  Clear a blockage near Lantern Junction.\n3.  Report unusual water coloration.\n\nPinned underneath: 'Try not to lose anything important. Again.  - Dot'", [["Initial it", func():
		stage("read_order")
		UI.say([["Dot", "Radio check. You've read it? Good. Test that lamp in the storage room before you go down."], ["Morrow", "You could say you were worried."], ["Dot", "I could requisition a new skeleton. That's paperwork."]])]])

func refresh() -> void:
	player.update_hat()
	_shutter.set_open(Game.has("lamp_tested") and Game.has("read_order"))
	if Game.has("hatch_open"):
		_hatch_lid.position = pos("hatch") + Vector3(1.5, 0.1, 0)
	if not Game.has("has_hat"):
		objective(Loc.translate("Follow the amber diamond to Locker 7. [%s/%s/%s/%s] move · Mouse look · [%s] take the hard hat and wrench.") % [Settings.key_label("move_forward"), Settings.key_label("move_left"), Settings.key_label("move_back"), Settings.key_label("move_right"), Settings.key_label("interact")], "locker")
	elif not Game.has("read_order"):
		objective(Loc.translate("Read the work order on the office desk — tonight's jobs are written there. [%s]") % Settings.key_label("interact"), "order")
	elif not Game.has("lamp_tested"):
		objective(Loc.translate("Test the helmet lamp in the dark storage room: press [%s] to switch it on. The shutter opens once it works.") % Settings.key_label("lamp"), Vector3(8.0, 0, 22.0))
	elif not Game.has("hatch_open"):
		objective(Loc.translate("Open the sewer hatch in the hatch room: hold [%s] on the wheel.") % Settings.key_label("interact"), "hatch")
	else:
		objective(Loc.translate("Climb down the hatch [%s] into the Service Tunnels, toward Pump 3.") % Settings.key_label("interact"), "hatch")

func intro() -> void:
	UI.say([["", "Morrow looks at his hand. One finger is missing."], ["", "He finds it in his lunchbox."],
		["Morrow", "Right. There you are. Good start to the shift."]])
