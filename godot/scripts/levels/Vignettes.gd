extends RefCounted
## Environmental storytelling: small scenes left behind in every district. Each one is recorded
## in the journal; examining all of a district's scenes lets Morrow draw a conclusion and
## turns up brass fittings for the workbench.

const Wings := preload("res://scripts/levels/Wings.gd")
const M := preload("res://scripts/world/Mats.gd")
const Models := preload("res://scripts/world/Models.gd")

## [kit piece, scale, title, what is there, Morrow's remark]
const DATA := {
	"prologue": {"clue": "The depot remembers Morrow better than Morrow does.", "scenes": [
		["cot", 0.85, "The night cot", "A cot made up with a blanket folded the way nobody folds blankets. A card: 'M. - in case you can't find home again. D.'", "Again?"],
		["bench", 0.8, "Height marks", "Pencil marks on the bench leg, each dated. The oldest reads 'first day back' and records a skeleton's height. It has not changed since.", "Very thorough. Very pointless."],
		["bucket", 1.0, "The mop rota", "A rota chalked on a bucket. Every name but one has been wiped and rewritten. Morrow's is scratched in with a nail.", "Somebody did not want me wiped off."]]},
	"ch1": {"clue": "Lantern Junction was never just blocked. Things were being flushed down it on purpose.", "scenes": [
		["bench", 0.8, "Lunch for two", "Two tin cups on a bench. One has grown a skin of turquoise. The other is still warm.", "Who is keeping it warm?"],
		["crate", 0.7, "Festival crate", "A crate stencilled NIGHT OF CLEAR WATERS - DOSING CONCENTRATE. Every bottle is empty.", "Leave yesterday behind. In bulk."],
		["frame", 0.8, "A face, removed", "A framed photograph hung low on the wall. Somebody has very carefully scraped out one of the faces.", "You can scrape the face. The frame still remembers the shape."],
		["cot", 0.85, "A sleeper's corner", "A bed roll, a child's drawing of a tall man in an orange vest, and the words THE ONE WHO DID NOT LEAVE.", "That is a lot of vest."]]},
	"ch2": {"clue": "The turbines run on more than water. The city has been powered by what it threw away.", "scenes": [
		["desk", 0.7, "Shift ledger", "'Output up eleven percent after festival night. Every year. Do not ask why. - Supervisor.'", "Asking why is in the handbook. Page two."],
		["bench", 0.8, "Ragpicker's collection", "Buttons, spectacles, one wedding shoe, each labelled with a street name instead of an owner.", "It is not stealing. It is filing."],
		["jar", 1.6, "A sample jar", "A sealed jar of turquoise water. Held to the ear, someone inside is counting stairs.", "Seventy-one. That is Dot's service stair."],
		["bucket", 1.1, "Burn dressing", "Scorched bandages soaking in a bucket, and an accident form that was never filed.", "If it is not on paper, the city thinks it did not happen."]]},
	"ch3": {"clue": "The old city was not abandoned. Its people forgot it was theirs.", "scenes": [
		["frame", 0.85, "Shopkeeper's portrait", "'Proprietor since always.' The varnish has been wiped where a hand touches it every morning.", "Someone still comes to say good morning."],
		["cot", 0.85, "A child's room", "A small bed with one roller skate under it. The other one is elsewhere.", "Elly, not so fast."],
		["desk", 0.7, "Undelivered post", "A stack of letters marked RETURN - ADDRESSEE DOES NOT RECALL.", "Return to what?"],
		["crate", 0.7, "Order 14 notices", "A crate of printed notices: YOUR STREET HAS BEEN SIMPLIFIED FOR YOUR COMFORT.", "I liked it complicated."]]},
	"ch4": {"clue": "Vale did not invent the forgetting. He industrialised it, and told himself it was kindness.", "scenes": [
		["desk", 0.7, "Vale's marginalia", "A procedures manual. Beside 'consent is assumed', in small neat writing: 'is it?' It has been crossed out twice.", "He asked. Then he stopped."],
		["cot", 0.85, "Recovery bed", "Restraint buckles, a glass of water, and a tally of days scratched by someone who kept losing count.", "Ask first. It is not a difficult rule."],
		["bench", 0.8, "Night crew's cards", "A hand of cards left mid-game. Four seats. The score pad lists D. Wren, M. Bell, A. Vale and 'the new lad'.", "M. Bell. I was winning."],
		["jar", 1.6, "Labelled: DO NOT RETURN", "A jar set apart from the others. The label gives a date eight minutes to midnight.", "Somebody wanted to keep those eight minutes from me."]]},
	"ch5": {"clue": "The Undertone is not an enemy that wants to drown the city. It wants not to be thrown away twice.", "scenes": [
		["frame", 0.8, "A door that opens nowhere", "A portrait hangs in mid-air above the walkway. It has Dot's glasses and somebody else's smile.", "It is putting people together from what it has."],
		["bench", 0.8, "Waiting bench", "A bench facing the black water, worn pale in one spot by years of sitting.", "It has been waiting to be asked."],
		["crate", 0.7, "Plant salvage", "A crate of hard hats from the overload. One has a crown of dents and the initials M.B.", "That one saved somebody."],
		["jar", 1.7, "The quiet jar", "No voices at all, only a child breathing slowly, asleep.", "Some things were given up to keep them safe."]]},
	"ch6": {"clue": "Whatever Morrow chooses, somebody has to be asked. That is the whole job.", "scenes": [
		["desk", 0.7, "The purge checklist", "'Step 9: notify those affected.' Step 9 has been removed with a razor.", "Page torn. Rule stands."],
		["phone", 1.0, "A dead telephone", "The handset hisses. Very far off, thousands of people are trying to remember the same song.", "Hold the line."],
		["bucket", 1.1, "Seventy-one stairs", "A thermos and a knee brace, left at the foot of the service stairs.", "She did owe the climb."]]},
}

static func flag_for(id: String, i: int) -> String:
	return "scene_%s_%d" % [id, i]

static func found(id: String) -> int:
	var n := 0
	for i in DATA.get(id, {"scenes": []})["scenes"].size():
		n += int(Game.has(flag_for(id, i)))
	return n

## Wall-side cells reachable on foot, spread as far apart from each other and from props as possible.
static func _spots(level, count: int) -> Array:
	var start: Vector2i = level.marks["start"][0]
	var seen := {start: true}
	var queue: Array = [start]
	var options: Array = []
	var taken: Array = []
	for name in level.marks:
		taken.append_array(level.marks[name])
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		# Story scenes never go inside a designed puzzle room.
		var in_room: bool = Wings.ROOMS.has(level.id) and Wings.LAYOUT[level.id]["rect"].has_point(c)
		if level.cell(c.x, c.y) == "." and not in_room:
			var walls := 0
			var clear := true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				walls += int(level.cell(c.x + d.x, c.y + d.y) in ["#", "_"])
			for q: Vector2i in taken:
				clear = clear and maxi(absi(q.x - c.x), absi(q.y - c.y)) > 1
			# Exactly one wall with open floor in front: never plugs a corridor.
			if walls == 1 and clear:
				options.append(c)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and not level.cell(n.x, n.y) in ["#", "_", "c"]:
				seen[n] = true
				queue.append(n)
	var chosen: Array = []
	var anchors: Array = taken.duplicate()
	while chosen.size() < count and not options.is_empty():
		var best: Vector2i = options[0]
		var best_d := -1.0
		for c: Vector2i in options:
			var near := INF
			for q: Vector2i in anchors:
				near = minf(near, Vector2(c - q).length())
			if near > best_d:
				best_d = near
				best = c
		chosen.append(best)
		anchors.append(best)
		options.erase(best)
	return chosen

static func populate(level) -> void:
	if not DATA.has(level.id):
		return
	var scenes: Array = DATA[level.id]["scenes"]
	var spots := _spots(level, scenes.size())
	for i in spots.size():
		var s: Array = scenes[i]
		var flag := flag_for(level.id, i)
		var c: Vector2i = spots[i]
		# Face away from the wall, or from the drop on open platforms.
		var d := Vector3.ZERO
		for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if level.cell(c.x + side.x, c.y + side.y) in ["#", "_"]:
				d = Vector3(side.x, 0, side.y)
		var n := M.node(level, level.to_world(c) + d * 0.68)
		n.rotation.y = atan2(d.x, d.z)
		var height := 0.0
		if s[0] == "frame":
			height = 1.6
			n.position += d * 0.3
		elif s[0] in ["jar", "phone"]:
			Models.piece(n, "crate", Vector3.ZERO, 0.2, Vector3.ONE * 0.9)
			height = 0.65 if s[0] == "jar" else -0.45
		Models.piece(n, s[0], Vector3(0, height, 0), 0.0, Vector3.ONE * float(s[1]))
		var glint := OmniLight3D.new()
		glint.light_color = Color("7ff0d8")
		glint.omni_range = 2.4
		glint.light_energy = 0.0 if Game.has(flag) else 0.7
		glint.position = Vector3(0, 1.5, -0.4)
		n.add_child(glint)
		level.interact(flag, n.position + n.basis * Vector3(0, 0, -0.55), "Examine: " + s[2], func():
			var fresh := not Game.has(flag)
			Game.set_flag(flag)
			Game.add_echo(s[2], s[3])
			glint.light_energy = 0.0
			Sfx.play("pickup", -8.0)
			var lines: Array = [["", s[3]], ["Morrow", s[4]]]
			if fresh and found(level.id) == scenes.size():
				var clue: String = DATA[level.id]["clue"]
				Game.add_echo("Conclusion: " + Game.LEVEL_NAMES[level.id], clue)
				Game.add_parts(3)
				lines.append(["Conclusion", clue + "  (+3 brass fittings)"])
			UI.say(lines), {"radius": 1.6})
