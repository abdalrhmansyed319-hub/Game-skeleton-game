extends Node
## Persistent run state, checkpoints, save slots and static content tables.

signal health_changed
signal inventory_changed
signal noise_made(position: Vector3, radius: float)
signal died
signal flags_changed

const MAX_TAPE := 4
const MAX_CHARGES := 6
## Bumped when a map changes shape. 7: the side wings of chapters 2, 4 and 5 were rebuilt.
const LAYOUT_VERSION := 7
const LEVEL_IDS := ["prologue", "ch1", "ch2", "ch3", "ch4", "ch5", "ch6"]
const LEVEL_NAMES := {
	"prologue": "Prologue: The Shift Begins", "ch1": "Chapter 1: Routine Blockage",
	"ch2": "Chapter 2: Water Has a Way", "ch3": "Chapter 3: The City We Forgot",
	"ch4": "Chapter 4: The Quiet Plant", "ch5": "Chapter 5: The Thing Beneath the City",
	"ch6": "Chapter 6: What We Keep",
	"i1": "Chapter 1, Part Two: The Overflow", "i2": "Chapter 2, Part Two: The Great Cistern",
	"i3": "Chapter 4, Part Two: The Press Line",
	"i4": "Chapter 3, Part Two: Lantern Street",
	"i5": "Chapter 5, Part Two: The Relay Gallery",
	"b1": "Chapter 5, Part Three: The Bell Chamber",
}
## What tonight's job is in each district, shown at the top of the journal's work
## order page so the chapter goal is never a mystery. The HUD tag only carries the
## current step; this is the whole assignment.
const BRIEFS := {
	"prologue": "Your first rounds: gear up at Locker 7, read Dot's work order on the office desk, test the helmet lamp in the dark storage room, then open the sewer hatch and head down to Pump 3.",
	"ch1": "Tonight's job (Dot's work order): inspect Pump 3 south-east of Lantern Junction, clear the junction blockage — close valve A, open the gates at B and C — and report the turquoise water to dispatch. Someone small is trapped behind the pipe-room grate. Get him out.",
	"i1": "Between chapters: climb out of the surge shaft before the water fills it. Keep moving up.",
	"ch2": "Job: restart the Floodworks lift by starting its three turbines, then ride it down. Couplings take a selector preset — follow the presets in your current order. The Listener below hunts by sound: keep moving quiet.",
	"i2": "Cross the Great Cistern on the deck walkway to reach the Old City Drains.",
	"ch3": "Job: reach the tram tunnel through the Old City Drains, cross past the Listener — walk the edges, start the fan, or throw a can — and search the Quiet Plant inspection office for equipment: the resonance tuner.",
	"i4": "Job: find the 3 tram fuses so the tram will run. The thing here is blind but hears everything — stay quiet and keep your distance.",
	"ch4": "Job: play the orientation recording in the Separator control room, fetch the breach kit at the east end of the plant floor, then shut the plant down safely: seal the white echo-flow pipe, disable the red power feed, close the blue coolant valve.",
	"i3": "Get through the press line and across the span to the hub below.",
	"ch5": "Job: recover the final day. Find the 3 maintenance tags, set them in order on the central timeline, then finish the three repair tasks — raise the walkway, free the locked ladder, seal the ruptured pipe — to reach the central console.",
	"b1": "Job: ring the great bell. Open the west and east sluices to wind the winch, lure the Listener away by banging the big ring, pull the bell release, and strike the bell.",
	"i5": "Job: throw the three relays to open the hatch route, then walk through to the reservoir.",
	"ch6": "Job: free Vale from the brace, restart the lift, pull him clear, then stabilise the reservoir — Pressure, Signal and Barrier, in any order — and go to the console.",
}

## Set-piece locations: the chapter they lead into -> the interlude played first.
const INTERLUDES := {"ch2": "i1", "ch3": "i2", "ch4": "i4", "ch5": "i3", "ch6": "i5"}
const TOOL_NAMES := {"wrench": "Pipe wrench", "hose": "Pressure hose", "tuner": "Resonance tuner", "sealant": "Sealant gun", "can": "Empty can"}
const TOOL_ORDER := ["wrench", "hose", "tuner", "sealant", "can"]

# id: [level, name, description, echo / note]
const COLLECTIBLES := {
	"lunch_tin": ["prologue", "Spare Finger Tin", "A mint tin labelled 'SPARES - DO NOT EAT'.", "Note: 'Morrow, third one this month. Label them. - D.'"],
	"crown": ["prologue", "Paper Crown", "A paper crown sealed in a jar.", "Echo: 'King of the depot! All hail! ...Put me down, the pair of you.'"],
	"badge": ["prologue", "Old Service Badge", "A brass badge with the name scratched away.", "Note: 'ISSUED TO SENIOR STAFF. RETURN ON SEPARATION.'"],
	"ring": ["ch1", "Wedding Ring", "A gold ring caught in a drain trap.", "Echo: 'If I don't remember the wedding, I can't miss him. Can I?'"],
	"duck": ["ch1", "Foreman Duck", "A tiny rubber duck wearing a painted hard hat.", "Echo: 'Squeak him when the pipe's clear. So I know you're all right.'"],
	"ticket": ["ch1", "Cracked Tram Ticket", "One return to Lantern Street. Never used.", "Note: 'Meet me by the lamps. Seven. Don't forget.'"],
	"recipe": ["ch2", "Washed Recipe Card", "Half the ingredients have washed away.", "Note: 'Gran's plum ... two cups of ... bake until the house smells like Sunday.'"],
	"whistle": ["ch2", "Shift Whistle", "A tin whistle with teeth marks.", "Echo: 'Two blasts means run. One means lunch. Don't mix them up.'"],
	"glove": ["ch2", "Burnt Glove", "A heavy work glove, scorched at the palm.", "Echo: 'The guard rail was off again. They said it never happened.'"],
	"sign": ["ch3", "Shop Bell", "The bell from a flooded shop door.", "Echo: 'Good morning! We're always open. We've always been open.'"],
	"locket": ["ch3", "Empty Locket", "Both picture frames are blank.", "Echo: 'I kept the locket. Why did I keep the locket?'"],
	"skate": ["ch3", "Single Roller Skate", "A child's skate, one wheel missing.", "Echo: 'Elly, not so fast! Elly!'"],
	"form": ["ch4", "Consent Form", "The signature line has been filled in by a machine.", "Note: 'CONSENT ASSUMED UNDER MUNICIPAL ORDER 14. - Office of Public Calm'"],
	"photo": ["ch4", "Crew Photograph", "The Quiet Plant night crew. One face is tall and bony-looking.", "Note: 'Back row: D. Wren, M. Bell, A. Vale. Friday.'"],
	"mug": ["ch4", "Chipped Mug", "'WORLD'S OKAYEST ENGINEER'.", "Echo: 'Morrow, you chipped your tooth on the mug, not the mug on your tooth.'"],
	"horse": ["ch5", "Wooden Horse", "A toy horse, worn smooth by small hands.", "Echo: 'He went to live on a farm. He went to live on a farm.'"],
	"watch": ["ch5", "Stopped Watch", "Stopped at eleven fifty-two.", "Echo: 'Eight minutes. Get them out. I can give you eight minutes.'"],
	"letter": ["ch5", "Unsent Letter", "The ink has run into a turquoise bloom.", "Note: 'Dot - if the plant goes, don't let them tidy me away.'"],
}

# id: [level, name, epilogue montage line]
const JOBS := {
	"depot_light": ["prologue", "Replace the broken depot light", "The depot light Morrow replaced burns through every night shift."],
	"junction_leak": ["ch1", "Repair the leaking junction", "Lantern Junction stays dry. Somebody has chalked a little skull on the pipe."],
	"turbine_intake": ["ch2", "Clear the turbine intake", "The Floodworks turbines hum evenly for the first time in years."],
	"tram_signal": ["ch3", "Restore the old tram signal", "An old tram signal blinks green beneath the city, waiting for no one, happily."],
	"intercom": ["ch4", "Reconnect the plant intercom", "The plant intercom now carries one rule: ask first."],
	"reservoir_lamp": ["ch5", "Repair the reservoir lamp", "Deep below, a yellow lamp marks the way back."],
}

var level_id := "prologue"
var flags := {}
var health := 4
var tape := 0
var tools: Array = []
var current_tool := ""
var charges := 6
var cans := 0
var collectibles: Array = []
var jobs: Array = []
var echoes: Array = []   # [title, text]
var difficulty := 1      # 0 Story, 1 Standard, 2 Night Shift
var checkpoint_pos: Array = []
var checkpoint_yaw := 0.0
var explored := {}       # "x,y" -> true for the current level
var ending := ""
var parts := 0
var upgrades: Array = []
var death_cause := ""    # what last harmed Morrow; read once by the recovery message

## Plain-language answer to "what got me, and what do I do about it?"
const DEATH_HINTS := {
	"ragpicker": "A ragpicker's swing landed. Dodge sideways as it strikes, or guard late to parry, then hit back.",
	"knuckler": "A knuckler pounced. Keep the lamp on it to hold it off; one blow scatters it.",
	"listener": "The Listener found him. It only hears: go slowly, and give it something else to listen to.",
	"lurker": "Something rose behind him. Watch the heaps; it cannot bear the lamp.",
	"steam": "Scalded. The gauge twitches and reads PRESSURE RISING before every burst.",
	"electric": "Live water. Look for the breaker before wading.",
	"press": "Caught under a press. A red lamp burns just before it drops.",
	"fall": "The plate gave way. Only the bright-riveted plates hold.",
	"sweep": "Caught by the sweep. Step out of the lit strip before the surge.",
	"choir": "Too close to the voices. It hunts by ear: use the falling water as cover.",
	"bell": "The bell came down on him. Get clear of the brass ring before it lands.",
	"dark": "Something in the dark reached him. Stay where the light falls.",
	"burst": "A seal blew. Read the gauges before turning the next valve.",
}

## Returns the hint for the last harm, then forgets it.
func take_death_hint() -> String:
	var hint: String = DEATH_HINTS.get(death_cause, "")
	death_cause = ""
	return hint

## [found, total] keepsakes for one district.
func district_keepsakes(id: String) -> Array:
	var found := 0
	var total := 0
	for k in COLLECTIBLES:
		if COLLECTIBLES[k][0] == id:
			total += 1
			found += int(k in collectibles)
	return [found, total]

## The nearest thing brass can buy, so fittings always point somewhere.
func next_upgrade_text() -> String:
	var best := ""
	for u in UPGRADES:
		if not u in upgrades and (best == "" or UPGRADES[u][1] < UPGRADES[best][1]):
			best = u
	if best == "":
		return ""
	var short: int = UPGRADES[best][1] - parts
	if short <= 0:
		return "%s: affordable at a maintenance station" % UPGRADES[best][0]
	return "%d more brass for %s" % [short, UPGRADES[best][0]]

## One line on leaving a chapter: what was found, what was left, what the brass is for.
func shift_report(id: String) -> String:
	if not id in LEVEL_IDS:
		return ""
	var bits: Array = []
	var k := district_keepsakes(id)
	if k[1] > 0:
		bits.append("keepsakes %d/%d" % k)
	for j in JOBS:
		if JOBS[j][0] == id:
			bits.append("optional job %s" % ("done" if j in jobs else "left undone"))
	var next := next_upgrade_text()
	if next != "":
		bits.append(next)
	if bits.is_empty():
		return ""
	return "SHIFT REPORT - %s: %s." % [LEVEL_NAMES[id].get_slice(":", 0), " / ".join(bits)]

# id: [name, cost, what it does]
const UPGRADES := {
	"lens": ["Ground-glass lamp lens", 8, "Helmet lamp reaches much further."],
	"soles": ["Felt boot soles", 10, "Footsteps carry far less."],
	"tank": ["Twin sealant tank", 6, "Sealant gun holds 9 charges."],
	"pouch": ["Deep tape pouch", 6, "Carry 6 rolls of repair tape."],
	"grip": ["Brass knuckle brace", 8, "Valves and heavy actions take half the time."],
}

func add_parts(n: int) -> void:
	parts += n
	inventory_changed.emit()

func max_tape() -> int:
	return 6 if "pouch" in upgrades else MAX_TAPE

func max_charges() -> int:
	return 9 if "tank" in upgrades else MAX_CHARGES

func buy(id: String) -> bool:
	if id in upgrades or parts < UPGRADES[id][1]:
		return false
	parts -= UPGRADES[id][1]
	upgrades.append(id)
	charges = max_charges()
	inventory_changed.emit()
	return true

func max_health() -> int:
	return 6 if difficulty == 0 else 4

func new_game(diff := 1) -> void:
	level_id = "prologue"
	flags = {}
	difficulty = diff
	health = max_health()
	tape = 0
	death_cause = ""
	tools = []
	current_tool = ""
	charges = MAX_CHARGES
	cans = 0
	collectibles = []
	jobs = []
	echoes = []
	checkpoint_pos = []
	explored = {}
	ending = ""
	parts = 0
	upgrades = []

func set_difficulty(d: int) -> void:
	difficulty = d
	health = mini(health, max_health())
	health_changed.emit()

func has(flag: String) -> bool:
	return flags.get(flag, false)

func set_flag(flag: String, value := true) -> void:
	if flags.get(flag, false) == value:
		return
	flags[flag] = value
	flags_changed.emit()

func has_tool(t: String) -> bool:
	return t in tools

func give_tool(t: String) -> void:
	if not t in tools:
		tools.append(t)
	current_tool = t
	inventory_changed.emit()

func select_tool(t: String) -> void:
	if t == "can" and cans <= 0:
		return
	if t != "can" and not t in tools:
		return
	current_tool = t
	inventory_changed.emit()

func next_tool() -> void:
	var avail: Array = []
	for t in TOOL_ORDER:
		if t in tools or (t == "can" and cans > 0):
			avail.append(t)
	if avail.is_empty():
		return
	select_tool(avail[(avail.find(current_tool) + 1) % avail.size()])

func damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit()
	if health == 0:
		died.emit()

func heal_with_tape() -> bool:
	if tape <= 0 or health >= max_health():
		return false
	tape -= 1
	health += 1
	health_changed.emit()
	inventory_changed.emit()
	return true

func add_tape() -> bool:
	if tape >= max_tape():
		return false
	tape += 1
	inventory_changed.emit()
	return true

func rest() -> void:
	health = max_health()
	charges = max_charges()
	health_changed.emit()
	inventory_changed.emit()

func make_noise(pos: Vector3, radius: float) -> void:
	noise_made.emit(pos, radius)

func add_echo(title: String, text: String) -> void:
	for e in echoes:
		if e[0] == title:
			return
	echoes.append([title, text])

func collect(id: String) -> void:
	if not id in collectibles:
		collectibles.append(id)
		var c: Array = COLLECTIBLES[id]
		add_echo(c[1], c[3])

func complete_job(id: String) -> void:
	if not id in jobs:
		jobs.append(id)
		add_parts(1)

# ---------------------------------------------------------------- persistence
func snapshot() -> Dictionary:
	return {
		"level_id": level_id, "flags": flags.duplicate(), "health": health, "tape": tape,
		"tools": tools.duplicate(), "current_tool": current_tool, "charges": charges, "cans": cans,
		"collectibles": collectibles.duplicate(), "jobs": jobs.duplicate(), "echoes": echoes.duplicate(true),
		"difficulty": difficulty, "checkpoint_pos": checkpoint_pos.duplicate(), "checkpoint_yaw": checkpoint_yaw,
		"explored": explored.duplicate(), "parts": parts, "upgrades": upgrades.duplicate(),
		"layout": LAYOUT_VERSION, "saved_at": Time.get_datetime_string_from_system(false, true),
	}

func restore(d: Dictionary) -> void:
	level_id = str(d.get("level_id", "prologue"))
	flags = d.get("flags", {}).duplicate()
	difficulty = int(d.get("difficulty", 1))
	health = int(d.get("health", max_health()))
	if health <= 0:
		health = max_health()
	tape = int(d.get("tape", 0))
	tools = d.get("tools", []).duplicate()
	current_tool = str(d.get("current_tool", ""))
	charges = int(d.get("charges", MAX_CHARGES))
	cans = int(d.get("cans", 0))
	collectibles = d.get("collectibles", []).duplicate()
	jobs = d.get("jobs", []).duplicate()
	echoes = d.get("echoes", []).duplicate(true)
	checkpoint_pos = d.get("checkpoint_pos", []).duplicate()
	checkpoint_yaw = float(d.get("checkpoint_yaw", 0.0))
	explored = d.get("explored", {}).duplicate()
	parts = int(d.get("parts", 0))
	upgrades = d.get("upgrades", []).duplicate()
	# An older save may stand inside a wing that no longer exists: restart that chapter's floor
	# plan from its entrance, keeping every flag, tool and find.
	if int(d.get("layout", 0)) < LAYOUT_VERSION and level_id in ["ch2", "ch4", "ch5"]:
		checkpoint_pos = []
		explored = {}

func slot_path(slot: String) -> String:
	return "user://save_%s.json" % slot

func save_to(slot: String) -> bool:
	var path := slot_path(slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(snapshot()))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	# Keep the last good file until the new one is in place.
	if not _parse_save(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

## True only for a save that can actually be loaded.
func has_save(slot: String) -> bool:
	return not read_save(slot).is_empty()

func read_save(slot: String) -> Dictionary:
	var path := slot_path(slot)
	var d := _parse_save(path)
	if d.is_empty() and FileAccess.file_exists(path):
		push_warning("Save '%s' is damaged; trying its backup." % slot)
		d = _parse_save(path + ".bak")
	return d

func _parse_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var d = json.data
	if not d is Dictionary or not LEVEL_NAMES.has(d.get("level_id", "")):
		return {}
	return d

## Keeps the checkpoint that a new shift is about to replace.
func backup_auto() -> void:
	if has_save("auto"):
		DirAccess.copy_absolute(slot_path("auto"), slot_path("previous"))

func describe_save(slot: String) -> String:
	var d := read_save(slot)
	if d.is_empty():
		return Loc.translate("Empty")
	return Loc.translate("%s  -  %d/18 found") % [Loc.translate(LEVEL_NAMES.get(d.get("level_id", ""), "?")), d.get("collectibles", []).size()]

## Reload a save. keep_found preserves pickups made after the checkpoint.
func load_from(slot: String, keep_found := false) -> bool:
	var d := read_save(slot)
	if d.is_empty():
		return false
	var found := collectibles.duplicate()
	var done := jobs.duplicate()
	var heard := echoes.duplicate(true)
	restore(d)
	if keep_found:
		for id in found:
			collect(id)
		for id in done:
			complete_job(id)
		for e in heard:
			add_echo(e[0], e[1])
	health_changed.emit()
	inventory_changed.emit()
	return true
