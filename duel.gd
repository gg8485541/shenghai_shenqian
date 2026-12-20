extends RefCounted
# One tick = 10 ms. The renderer may slow or freeze simulation, never skip a hit.
signal cue(kind: String, amount: int)
const DRILL = 0
const SHIELD = 1
var hp := 40
var boss := 80
var clock := 0
var aim := DRILL
var armor := 0
var nails := 0
var joints := [24,12]
var broken := -1
var broken_at := -1
var auto := true
var variant := true
var used := false
var fired := false
var reversed := false
var power := 0
var window := false

func _init(life := 40, automatic := true, a1 := true):
	hp = life
	auto = automatic
	variant = a1
	aim = DRILL if hp > 4 else SHIELD

func over() -> bool:
	return hp <= 0 or boss <= 0

func target(which: int):
	if broken < 0 and not over():
		aim = which

static func tier(t: int) -> int:
	if t < 400 or t > 800: return 20
	if t < 600: return 24
	if t < 750: return 28
	return 32

func hurt(damage: int, kind: String):
	boss = maxi(0, boss - damage)
	cue.emit(kind,damage)

func sever():
	if broken >= 0: return
	broken = aim
	joints[aim] = 0
	broken_at = clock
	power = tier(clock)
	cue.emit("break",broken)
	if auto: graft()

func graft():
	if broken < 0 or used or over(): return
	used = true
	if broken == SHIELD:
		nails = 3
		armor = 8
	cue.emit("attach",broken)
	if broken == DRILL and (power in [20,32] or clock >= 800):
		fire()

func fire():
	if fired or over(): return
	fired = true
	window = variant and power in [24,28] and clock == 800
	hurt(power, "pierce")

func action():
	if over(): return
	if not used: graft()
	elif window:
		reversed = true
		window = false
		hurt(6,"reverse")

func strike(damage: int):
	cue.emit("enemy",damage)
	if nails > 0:
		nails -= 1
		cue.emit("block",nails)
		if nails == 2: hurt(12,"saw")
	else:
		var loss = maxi(0,damage - armor)
		armor = maxi(0,armor - damage)
		hp = maxi(0,hp - loss)
		cue.emit("wound",loss)

func tick():
	if over(): return
	clock += 1
	if clock >= 900: window = false
	if clock % 100 != 0: return
	if broken < 0:
		joints[aim] -= 4
	hurt(4,"claw")
	if broken < 0 and joints[aim] <= 0: sever()
	if over(): return
	if clock == 400 and broken != DRILL: cue.emit("warm",0)
	if clock == 800:
		if broken != DRILL: strike(18)
		elif used: fire()
	elif clock >= 1200 and clock % 400 == 0:
		strike(4)
