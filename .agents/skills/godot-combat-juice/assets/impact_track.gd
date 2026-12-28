extends RefCounted
# One active presentation cue per actor. Call once after resolving a combat step.
const PRIORITY := {"borrow":1, "counter":2, "perfect":3, "finish":4, "reversal":5}
const HOLD := {"break":0.045, "borrow":0.0, "counter":0.050, "perfect":0.055, "finish":0.075, "reversal":0.105}
const LIFE := {"borrow":0.38, "counter":0.42, "perfect":0.88, "finish":0.85, "reversal":1.08}
var kind := ""
var age := 0.0
var hold_left := 0.0
var terminal := false
var last_step := -1

func reset() -> void:
	kind = ""
	age = 0.0
	hold_left = 0.0
	terminal = false
	last_step = -1

# Submit all events for one monotonically increasing step together.
# Return only the newly accepted lead cue for camera / sound.
func resolve(step: int, events: Array) -> String:
	if terminal or step <= last_step:
		return ""
	last_step = step
	var winner := ""
	for key in events:
		hold_left = maxf(hold_left, HOLD.get(key, 0.0))
		if PRIORITY.get(key, 0) > PRIORITY.get(winner, 0):
			winner = key
	if winner == "" or PRIORITY.get(winner, 0) < PRIORITY.get(kind, 0):
		return ""
	if winner == kind and age < 0.18:
		return ""
	kind = winner
	age = 0.0
	terminal = kind in ["finish", "reversal"]
	return kind

# Wall time updates the presentation envelope, even during a local hold.
# Returned delta is for local pose / particle playback only.
func advance(dt: float, paused: bool = false) -> float:
	if paused or dt <= 0.0:
		return 0.0
	var frozen := minf(hold_left, dt)
	hold_left -= frozen
	age += dt
	if kind != "" and age >= LIFE[kind]:
		kind = ""
	var speed := 1.0
	if kind == "perfect":
		speed = lerpf(0.38, 1.0, smoothstep(0.09, 0.32, age))
	elif terminal:
		speed = lerpf(0.28, 1.0, smoothstep(0.12, 0.41, age))
	return (dt - frozen) * speed
