extends RefCounted
## The finale relay. Three bands read the way the resonance tuner reads them; each coil turns
## more than one band, so the player has to work out an order. The signal to send is the one
## the inspection office taught in chapter 3, not one printed on the panel.

const STATES := ["silent", "steady", "pulsing"]
const BANDS := ["LOW", "MIDDLE", "HIGH"]
const COILS := ["A", "B", "C"]
const WIRING := [[0, 1], [1, 2], [2]]   # bands each coil turns
const START := [0, 2, 2]
const TARGET := [1, 2, 0]               # low steady, middle pulsing, high silent
## The false Dots from the signal box, for anyone who sends one of them back.
const FALSE_VOICES := {"A": [1, 1, 0], "C": [0, 0, 0]}

static func turn(state: Array, coil: int) -> void:
	for band in WIRING[coil]:
		state[band] = (state[band] + 1) % STATES.size()

static func solved(state: Array) -> bool:
	return state == TARGET

static func false_voice(state: Array) -> String:
	for name in FALSE_VOICES:
		if state == FALSE_VOICES[name]:
			return name
	return ""

static func wiring_text(coil: int) -> String:
	return " + ".join(WIRING[coil].map(func(b): return BANDS[b]))

static func signal_text(state: Array) -> String:
	return "  /  ".join(range(BANDS.size()).map(func(b): return "%s %s" % [BANDS[b], STATES[state[b]]]))
