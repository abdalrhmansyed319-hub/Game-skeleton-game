extends RefCounted
## Card scripts for the opening, the three epilogues and the credits.

const NAMES := {"return": "Return the Memories", "preserve": "Preserve the Undertone", "purge": "Purge the Reservoir"}

static func opening() -> Array:
	return [
		{"art": "city", "text": "Rain falls over Brindlewick. Festival banners hang across the streets."},
		{"art": "city", "speaker": "Radio", "text": "\"Leave yesterday behind at the Night of Clear Waters!\""},
		{"art": "city", "text": "BRINDLEWICK: NOTHING TROUBLES US FOR LONG."},
		{"art": "black", "text": "Below the streets, someone has to keep it all flowing. Tonight, as every night, that is Morrow."},
	]

static func epilogue(which: String) -> Array:
	var cards: Array = []
	match which:
		"return":
			cards = [
				{"art": "water", "text": "Morrow opens the sluices a quarter turn at a time. The memories go home in a slow wave."},
				{"art": "water", "speaker": "Undertone", "text": "\"Will they remember us?\""},
				{"art": "water", "speaker": "Morrow", "text": "\"They'll remember enough to begin.\""},
				{"art": "hearing", "time": 9.0, "text": "Months later, public hearings take place. Dot runs a support line. Vale faces investigation."},
				{"art": "hearing", "time": 9.0, "text": "There is grief, and anger, and a great deal of paperwork. Morrow repairs a surface fountain while people leave flowers nearby."},
			]
		"preserve":
			cards = [
				{"art": "water", "text": "Morrow isolates the reservoir and runs one safe line to a speaker. The Undertone will hold what it holds until someone asks."},
				{"art": "office", "time": 9.0, "text": "A new municipal office opens: MEMORY INQUIRIES AND RETURNS. There is, of course, a queue."},
				{"art": "office", "time": 9.0, "text": "Pip sleeps on the reception desk. The Undertone answers questions through a speaker, cautiously learning to speak as one voice."},
			]
		_:
			cards = [
				{"art": "water", "time": 8.0, "text": "Morrow turns the purge key. The Undertone does not scream."},
				{"art": "water", "speaker": "Undertone", "text": "\"Was any of it real?\""},
				{"art": "water", "time": 8.0, "text": "Morrow cannot answer before the water goes still."},
				{"art": "festival", "time": 9.0, "text": "Brindlewick celebrates another cheerful festival. Dot leaves the sanitation department."},
				{"art": "locker", "time": 9.0, "text": "Morrow continues working. He keeps a child's red shoe in his locker."},
			]
	for id in Game.jobs:
		cards.append({"art": "city" if which != "preserve" else "office", "time": 6.0, "text": Game.JOBS[id][2]})
	return cards

static func summary() -> String:
	return "Outcome: %s\nOptional memories discovered: %d of 18\nMaintenance jobs completed: %d of 6\nPip: rescued" % [
		NAMES.get(Game.ending, "?"), Game.collectibles.size(), Game.jobs.size()]

static func credits() -> Array:
	return [
		{"art": "black", "speaker": "LAST SHIFT BELOW", "time": 8.0, "text": summary()},
		{"art": "black", "speaker": "Morrow", "time": 8.0, "text": "Morrow finishes his shift knowing who he was, and choosing who he wants to be."},
	]
